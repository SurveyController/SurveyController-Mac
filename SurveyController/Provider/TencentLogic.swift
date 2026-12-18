import Foundation
import CoreFoundation

enum TencentLogic {
    private static let questionID = try! NSRegularExpression(pattern: #"\bq-[A-Za-z0-9_-]+\b"#, options: .caseInsensitive)
    private static let pageID = try! NSRegularExpression(pattern: #"\bp-[A-Za-z0-9_-]+\b"#, options: .caseInsensitive)
    private static let endings = ["submit", "finish", "complete", "end", "结束", "提交", "完成"]

    private struct Rules {
        var jumps: [ProviderJSON] = []
        var conditions: [ProviderJSON] = []
        var targets: [ProviderJSON] = []
        var hasJump = false
        var hasCondition = false
        var hasTargets = false
        var incomplete = false
    }

    static func attach(_ metadata: [SurveyQuestionMeta], raw: [ProviderJSON], rule: Any? = nil) throws -> [SurveyQuestionMeta] {
        let questions = Dictionary(metadata.map { ($0.providerQuestionId, $0.num) }, uniquingKeysWith: { first, _ in first })
        let pages = Dictionary(metadata.map { ($0.providerPageId, $0.num) }, uniquingKeysWith: { first, _ in first })
        let final = (metadata.last?.num ?? 0) + 1
        var rules: [Int: Rules] = [:]
        var referencesByNumber: [Int: [String]] = [:]

        func addJump(number: Int, index: Int, value: Any?, optionText: String = "") {
            guard !isEmpty(value) else { return }
            rules[number, default: Rules()].hasJump = true
            let target = jumpTarget(value, questions: questions, pages: pages, final: final)
            if let target {
                rules[number, default: Rules()].jumps.append([
                    "option_index": index, "jumpto": target, "option_text": optionText,
                    "terminates_survey": target == final,
                ])
            } else {
                rules[number, default: Rules()].incomplete = true
            }
        }

        for question in raw {
            guard let number = questions[question.text("id")] else { continue }
            addJump(number: number, index: -1, value: question["goto"])
            for (index, option) in question.objects("options").enumerated() {
                addJump(number: number, index: index, value: option["goto"], optionText: option.text("text"))
                guard !isEmpty(option["display"]) else { continue }
                rules[number, default: Rules()].hasTargets = true
                let references = ids(option["display"], matching: questionID)
                let targets = references.compactMap { questions[$0] }
                if references.isEmpty || targets.count != references.count {
                    rules[number, default: Rules()].incomplete = true
                }
                for target in targets {
                    rules[number, default: Rules()].targets.append([
                        "target_question_num": target, "condition_mode": "selected", "condition_option_indices": [index],
                    ])
                    rules[target, default: Rules()].hasCondition = true
                    rules[target, default: Rules()].conditions.append([
                        "condition_question_num": number, "condition_mode": "selected", "condition_option_indices": [index],
                    ])
                }
            }
            let refer = ids(question["refer"], matching: questionID)
            if !refer.isEmpty {
                referencesByNumber[number] = refer
                rules[number, default: Rules()].hasCondition = true
            }
            if !isEmpty(question["hidden"]) {
                rules[number, default: Rules()].hasCondition = true
            }
        }

        try attachModel(rule, raw: raw, questions: questions, final: final, rules: &rules)
        for (number, references) in referencesByNumber where rules[number]?.conditions.isEmpty != false {
            rules[number, default: Rules()].incomplete = true
            for reference in references {
                if let source = questions[reference] {
                    rules[source, default: Rules()].hasTargets = true
                    rules[source, default: Rules()].incomplete = true
                }
            }
        }

        return metadata.map { meta in
            guard let parsed = rules[meta.num] else { return meta }
            var result = meta
            result.hasJump = parsed.hasJump
            result.jumpRules = parsed.jumps
            result.hasDisplayCondition = parsed.hasCondition
            result.displayConditions = parsed.conditions
            result.hasDependentDisplayLogic = parsed.hasTargets
            result.controlsDisplayTargets = parsed.targets
            let incomplete = parsed.incomplete || (parsed.hasCondition && parsed.conditions.isEmpty)
            result.logicParseStatus = incomplete ? logicParseStatusIncomplete : logicParseStatusComplete
            if incomplete {
                result.unsupported = true
                result.unsupportedReason = "腾讯问卷逻辑规则未完整解析"
            }
            return result
        }
    }

    private static func attachModel(
        _ value: Any?, raw: [ProviderJSON], questions: [String: Int], final: Int, rules: inout [Int: Rules]
    ) throws {
        guard let value, !(value is NSNull), value as? String != "" else { return }
        let document: ProviderJSON?
        if let text = value as? String {
            document = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? ProviderJSON
        } else {
            document = value as? ProviderJSON
        }
        guard let document, let model = (document["model"] ?? []) as? [ProviderJSON] else {
            throw SurveyProviderStatusError("腾讯问卷元数据 rule 格式异常")
        }
        guard !model.isEmpty else { return }
        guard document["version"] as? String == "3.0" else {
            throw SurveyProviderStatusError("暂不支持该版本的腾讯问卷逻辑")
        }
        var options: [String: [ProviderJSON]] = [:]
        for item in raw where item.text("type").lowercased() != "description" {
            let id = item.text("id")
            guard !id.isEmpty, options[id] == nil else {
                throw SurveyProviderStatusError("腾讯问卷题目 ID 缺失或重复")
            }
            options[id] = item.objects("options")
        }
        for (offset, statement) in model.enumerated() {
            let error = SurveyProviderStatusError("腾讯问卷第 \(offset + 1) 条逻辑规则无效或暂不支持")
            let groups = statement.objects("condition")
            let actions = statement.objects("expects")
            guard statement.text("type") == "ConditionStatement", groups.count == 1,
                  let condition = groups[0]["condition"] as? ProviderJSON, condition.text("action") == "selectOn",
                  let subjects = condition["subjects"] as? [String], let first = subjects.first, !actions.isEmpty,
                  let id = first.components(separatedBy: "::").first, let source = questions[id],
                  let choices = options[id] else { throw error }
            var indices: [Int] = []
            for subject in subjects {
                let parts = subject.components(separatedBy: "::")
                guard parts.count == 2, parts[0] == id, !parts[1].isEmpty else { throw error }
                let matches = choices.indices.filter { choices[$0].text("id") == parts[1] }
                guard matches.count == 1 else { throw error }
                if !indices.contains(matches[0]) { indices.append(matches[0]) }
            }
            for action in actions {
                switch action.text("action") {
                case "BranchToAction" where action.text("from") == id:
                    guard let to = action["to"] as? String,
                          let target = to == "END" ? final : questions[to] else { throw error }
                    rules[source, default: Rules()].hasJump = true
                    for index in indices {
                        if rules[source]?.jumps.contains(where: {
                            $0.int("option_index") == index && $0.int("jumpto") == target
                        }) == true { continue }
                        rules[source, default: Rules()].jumps.append([
                            "option_index": index, "jumpto": target, "terminates_survey": to == "END",
                        ])
                    }
                case "ShowAction":
                    guard let objects = action["objects"] as? [String], !objects.isEmpty else { throw error }
                    for object in objects {
                        guard let target = questions[object] else { throw error }
                        if rules[target]?.conditions.contains(where: {
                            $0.int("condition_question_num") == source && $0["condition_option_indices"] as? [Int] == indices
                        }) == true { continue }
                        rules[source, default: Rules()].hasTargets = true
                        rules[source, default: Rules()].targets.append([
                            "target_question_num": target, "condition_mode": "selected", "condition_option_indices": indices,
                        ])
                        rules[target, default: Rules()].hasCondition = true
                        rules[target, default: Rules()].conditions.append([
                            "condition_question_num": source, "condition_mode": "selected", "condition_option_indices": indices,
                        ])
                    }
                default: throw error
                }
            }
        }
    }

    private static func isEmpty(_ value: Any?) -> Bool {
        guard let value, !(value is NSNull) else { return true }
        if let values = value as? [Any] { return values.isEmpty }
        if let values = value as? ProviderJSON { return values.isEmpty }
        if let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() { return !number.boolValue }
        return JSONCoercion.asTrimmedString(value).isEmpty
    }

    private static func ids(_ value: Any?, matching regex: NSRegularExpression, depth: Int = 0) -> [String] {
        guard let value, depth < 6 else { return [] }
        if let object = value as? ProviderJSON {
            return object.keys.sorted().flatMap { ids($0, matching: regex, depth: depth + 1) + ids(object[$0], matching: regex, depth: depth + 1) }
        }
        if let list = value as? [Any] {
            return list.flatMap { ids($0, matching: regex, depth: depth + 1) }
        }
        let text = JSONCoercion.asTrimmedString(value)
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range, in: text).map { String(text[$0]) }
        }
    }

    private static func jumpTarget(_ value: Any?, questions: [String: Int], pages: [String: Int], final: Int) -> Int? {
        if isEmpty(value) { return nil }
        let text = JSONCoercion.asTrimmedString(value)
        if let number = Int(text), number > 0 { return number }
        if let number = ids(value, matching: questionID).compactMap({ questions[$0] }).first { return number }
        if let number = ids(value, matching: pageID).compactMap({ pages[$0] }).first { return number }
        let description = String(describing: value).lowercased()
        return endings.contains { description.contains($0) } ? final : nil
    }
}

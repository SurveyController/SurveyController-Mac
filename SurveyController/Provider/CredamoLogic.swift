import Foundation

enum CredamoLogic {
    private static func present(_ value: Any?) -> Bool {
        guard let value, !(value is NSNull) else { return false }
        if let array = value as? [Any] { return !array.isEmpty }
        if let object = value as? ProviderJSON { return !object.isEmpty }
        if let number = value as? NSNumber { return number.boolValue }
        return (value as? String) != ""
    }

    private static func option(_ raw: ProviderJSON, _ rule: ProviderJSON) -> Int? {
        guard let locator = rule["choiceLocator"] as? String, !locator.isEmpty else { return nil }
        return raw.objects("choices").firstIndex { $0.text("choiceNo") == locator }
    }

    private static func jump(
        _ source: ProviderJSON, _ rule: ProviderJSON, numbers: [String: Int], end: Int
    ) -> ProviderJSON? {
        guard !present(rule["locator"]), !present(rule["skipEndUrl"]),
              rule["questionId"] == nil || rule["questionId"] is NSNull || rule.text("questionId") == source.text("questionId"),
              let op = rule.integerField("condition") else { return nil }
        let destination = rule.text("skipToDestination")
        let terminates = ["ENDOFSURVEY", "ENDOFERROR"].contains(destination)
        guard let target = terminates ? end : numbers[destination] else { return nil }
        var jump: ProviderJSON = ["jumpto": target, "terminates_survey": terminates, "option_index": -1]
        if destination == "ENDOFERROR" { jump["rejects_survey"] = true }
        switch (source.int("questionType"), op) {
        case (2, 1...2), (11, 5...6):
            guard source.int("questionType") != 11 || source.int("appType") != 0 else { return nil }
            guard let index = option(source, rule) else { return nil }
            jump["option_index"] = index
            jump["condition_mode"] = [1, 5].contains(op) ? "selected" : "not_selected"
        case (2, 3): break
        case (1, 5...6):
            guard let input = rule["inputValue"] as? String else { return nil }
            jump["condition_mode"] = op == 5 ? "text_equals" : "text_not_equals"
            jump["condition_value"] = input
        default: return nil
        }
        return jump
    }

    static func attach(_ questions: inout [SurveyQuestionMeta], raw: [ProviderJSON]) throws {
        var byID: [String: Int] = [:]
        for index in questions.indices {
            let id = questions[index].providerQuestionId
            if id.isEmpty { continue }
            guard byID.updateValue(index, forKey: id) == nil else {
                throw SurveyProviderStatusError("见数问卷返回了重复的题目 ID")
            }
        }
        let numbers = byID.mapValues { questions[$0].num }
        let end = (questions.last?.num ?? 0) + 1
        var incomplete = Set<Int>()
        for (index, item) in raw.enumerated() {
            if present(item["skipLogic"]) {
                questions[index].hasJump = true
                let rules = item.objects("skipLogic")
                let jumps = rules.compactMap { jump(item, $0, numbers: numbers, end: end) }
                questions[index].jumpRules = jumps
                if rules.isEmpty || jumps.count != rules.count { incomplete.insert(index) }
            }
            guard present(item["displayLogic"]) else { continue }
            questions[index].hasDisplayCondition = true
            let conditions = item.objects("displayLogic")
            guard conditions.count == 1, let rule = conditions.first,
                  let source = byID[rule.text("sourceQuestionId")], raw[source].int("questionType") == 2,
                  let choice = option(raw[source], rule), let op = rule.integerField("operator"), [1, 2].contains(op),
                  rule.integerField("logicType") == 1, !present(rule["questionIsInLoop"]),
                  !present(rule["leftOperand"]), !present(rule["rightOperand"]) else {
                incomplete.insert(index)
                continue
            }
            let from = questions[source].num
            let to = questions[index].num
            var fields: ProviderJSON = ["condition_mode": op == 1 ? "selected" : "not_selected", "condition_option_indices": [choice]]
            if from > to { fields["evaluate_in_order"] = true }
            questions[index].displayConditions.append(fields.merging(["condition_question_num": from]) { _, next in next })
            questions[source].hasDependentDisplayLogic = true
            questions[source].controlsDisplayTargets.append(fields.merging(["target_question_num": to]) { _, next in next })
        }
        for index in questions.indices where HttpLogicPlanner.questionHasSurveyLogic(questions[index]) {
            questions[index].logicParseStatus = incomplete.contains(index) ? logicParseStatusIncomplete : logicParseStatusComplete
        }
    }
}

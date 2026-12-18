import XCTest
@testable import SurveyController

final class ProviderStateTests: XCTestCase {
    func testServerCountdownAcrossMidnight() throws {
        let html = """
        <script type="text/javascript">
        var isRunning = 0;
        var nowTime = "2026-12-31 23:59:50";
        </script><div id="divstarttime" left="15"></div>
        """
        XCTAssertThrowsError(try WjxHtmlParser.raiseWjxPageStateErrors(html)) {
            XCTAssertTrue($0 is SurveyNotOpenError)
            XCTAssertTrue($0.localizedDescription.contains("2027-01-01 00:00:05（北京时间）"))
        }
        XCTAssertThrowsError(try WjxHtmlParser.raiseWjxPageStateErrors(html.replacingOccurrences(of: "15", with: "0"))) {
            XCTAssertTrue($0 is SurveyStoppedError)
        }
        for invalid in [
            "<div id='divstarttime' left='1'></div>",
            "<div id='divstarttime' left='-1'></div>",
            html + "<div id='divstarttime' left='0'></div>",
            html + "<script>var isRunning = 1;</script>",
            html.replacingOccurrences(of: "12-31", with: "02-31"),
        ] {
            XCTAssertThrowsError(try WjxHtmlParser.raiseWjxPageStateErrors(invalid)) {
                XCTAssertFalse($0 is SurveyNotOpenError)
                XCTAssertFalse($0 is SurveyStoppedError)
            }
        }
    }

    func testIgnoreStatusInQuestionsAndNonExecutableScript() throws {
        try WjxHtmlParser.raiseWjxPageStateErrors("""
        <script src="unused">var isRunning = 0;</script>
        <script type="application/json">var isRunning = 0;</script>
        <div id="divQuestion"><div topic="1">问卷已停止，问卷已暂停，开放时间</div></div>
        """)
    }

    func testWeixinFlagSurvivesConfigurationWithoutChangingUserAgentSettings() throws {
        XCTAssertNil(try WjxHtmlParser.checkPageAndReadWeixinFlag("<script src='other'>var allowWeiXin = 1;</script>"))
        for enabled in [true, false] {
            let script = "<script>var allowWeiXin = \(enabled ? 1 : 0);</script>"
            var config = RuntimeConfig()
            config.allowWeixin = try WjxHtmlParser.checkPageAndReadWeixinFlag(script)
            let loaded = try ConfigCodec.deserializeRuntimeConfig(ConfigCodec.serializeRuntimeConfig(config))
            XCTAssertEqual(loaded.allowWeixin, enabled)
            XCTAssertEqual(loaded.randomUaRatios, config.randomUaRatios)
        }
    }

    func testTypedPlatformStatus() throws {
        XCTAssertThrowsError(try TencentProvider.checkAvailability(meta: ["status": 3])) { XCTAssertTrue($0 is SurveyStoppedError) }
        XCTAssertThrowsError(try TencentProvider.checkAvailability(meta: ["started_on": 1], questions: ["code": 20001])) {
            XCTAssertTrue($0.localizedDescription.contains("1970-01-01 08:00:01"))
        }
        XCTAssertThrowsError(try TencentProvider.checkAvailability(meta: ["started_on": -1], questions: ["code": 20001])) {
            XCTAssertEqual($0.localizedDescription, "腾讯问卷尚未开放")
        }
        XCTAssertThrowsError(try CredamoProvider.checkAvailability(["surveyStatus": 1])) { XCTAssertTrue($0 is SurveyPausedError) }
        try CredamoProvider.checkAvailability(["surveyStatus": true])
        try TencentProvider.checkAvailability(meta: ["status": "3"], questions: ["code": 20001.0])
    }

    private func parse(_ text: String) throws -> [ProviderJSON] {
        try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [ProviderJSON])
    }

    func testTencentRulesAndLegacyTargets() throws {
        let raw = try parse(#"[{"id":"q-1","page_id":"p-1","title":"入口","type":"checkbox","options":[{"id":"o-1","text":"选项1"},{"id":"o-2","text":"选项2"},{"id":"o-3","text":"选项3"}]},{"id":"q-2","page_id":"p-1","type":"text","title":"内容"}]"#)
        let rule = #"{"version":"3.0","model":[{"type":"ConditionStatement","condition":[{"condition":{"action":"selectOn","subjects":["q-1::o-3","q-1::o-1","q-1::o-3"]}}],"expects":[{"action":"ShowAction","objects":["q-2"]}]}]}"#
        let show = try TencentProvider.standardize(raw, rule: rule)
        XCTAssertEqual(show[1].displayConditions.first?["condition_option_indices"] as? [Int], [2, 0])
        XCTAssertEqual(show[0].controlsDisplayTargets.first?.int("target_question_num"), 2)
        for selection in 0...2 {
            let plan = try HttpLogicPlanner.buildPlan(show) { AnswerAction(questionNum: $0.num, selectedIndices: [selection]) }
            XCTAssertEqual(plan.skippedQuestionNums, selection == 1 ? [2] : [])
        }
        let branch = try TencentProvider.standardize(raw, rule: #"{"version":"3.0","model":[{"type":"ConditionStatement","condition":[{"condition":{"action":"selectOn","subjects":["q-1::o-3","q-1::o-1","q-1::o-3"]}}],"expects":[{"action":"BranchToAction","from":"q-1","to":"END"}]}]}"#)
        XCTAssertEqual(branch[0].jumpRules.count, 2)
        let end = try HttpLogicPlanner.buildPlan(branch) { AnswerAction(questionNum: $0.num, selectedIndices: [2]) }
        XCTAssertTrue(end.terminatedEarly)
        XCTAssertEqual(end.skippedQuestionNums, [2])
        XCTAssertThrowsError(try TencentProvider.standardize(raw, rule: rule.replacingOccurrences(of: "o-1", with: "missing")))
        XCTAssertThrowsError(try TencentProvider.standardize(raw, rule: rule.replacingOccurrences(of: "3.0", with: "4.0")))
        var legacy = raw
        legacy[0]["goto"] = "q-2"
        XCTAssertEqual(try TencentProvider.standardize(legacy)[0].jumpRules.first?.int("jumpto"), 2)
        XCTAssertEqual(QuestionMetaNormalizer.normalizeJumpRules([["target_question": 2]]).first?.int("jumpto"), 2)
    }

    func testCredamoConditionalEndBeatsUnconditionalRejection() throws {
        let raw: [ProviderJSON] = [
            ["questionType": 2, "questionId": "a", "choices": [["choiceNo": 7], ["choiceNo": 8]],
             "skipLogic": [
                ["condition": 3, "skipToDestination": "ENDOFERROR"],
                ["condition": 1, "choiceLocator": "8", "skipToDestination": "ENDOFSURVEY"],
             ]],
            ["questionType": 1, "questionId": "b"],
        ]
        let questions = try CredamoProvider.standardize(raw)
        let end = try HttpLogicPlanner.buildPlan(questions) { AnswerAction(questionNum: $0.num, selectedIndices: [1]) }
        XCTAssertTrue(end.terminatedEarly)
        XCTAssertThrowsError(try HttpLogicPlanner.buildPlan(questions) {
            AnswerAction(questionNum: $0.num, selectedIndices: [0])
        }) { XCTAssertTrue($0.localizedDescription.contains("拒收")) }
    }

    func testCredamoConditionsSurviveRoundTripAndRejectInvalidRules() throws {
        let raw = try parse(#"[{"questionId":"a","questionType":2,"qstNo":"Q3","choices":[{"choiceNo":11,"display":"是"},{"choiceNo":12,"display":"否"}],"skipLogic":[{"condition":2,"choiceLocator":"11","skipToDestination":"c"}]},{"questionId":"b","questionType":1,"qstNo":"Q1","setting":{"isForceResponse":true},"displayLogic":[{"sourceQuestionId":"a","choiceLocator":"11","operator":1,"logicType":1}],"skipLogic":[{"condition":5,"inputValue":"取消","skipToDestination":"ENDOFERROR"}]},{"questionId":"c","questionType":1,"qstNo":"Q2"}]"#)
        let questions = cloneSurveyQuestionMetas(try CredamoProvider.standardize(raw), defaultProvider: .credamo)
        XCTAssertEqual(questions.map(\.num), [1, 2, 3])
        XCTAssertTrue(questions[1].required)
        XCTAssertEqual(questions[1].displayNum, 1)
        XCTAssertEqual(questions[0].jumpRules.first?.text("condition_mode"), "not_selected")
        let plan = try HttpLogicPlanner.buildPlan(questions) { AnswerAction(questionNum: $0.num, selectedIndices: [1]) }
        XCTAssertEqual(plan.skippedQuestionNums, [2])
        XCTAssertThrowsError(try HttpLogicPlanner.buildPlan(questions) {
            AnswerAction(questionNum: $0.num, selectedIndices: [0], textValues: [" 取消 "])
        }) { XCTAssertTrue($0.localizedDescription.contains("拒收")) }
        XCTAssertThrowsError(try CredamoProvider.standardize([raw[0], raw[0]]))
        var invalid = raw
        invalid[0]["skipLogic"] = [["condition": 1, "choiceLocator": "77", "skipToDestination": "b"]]
        let blocked = cloneSurveyQuestionMetas(try CredamoProvider.standardize(invalid), defaultProvider: .credamo)
        XCTAssertFalse(HttpLogicPlanner.fallbackReason(blocked).isEmpty)
    }
}

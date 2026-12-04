import XCTest
@testable import Tegami

final class TegamiTests: XCTestCase {
    /// A server response in the exact shape of backend/worker/src/schema.ts.
    let serverJSON = """
    {"readable":true,"is_official":true,"sender":{"name":"Japan Pension Service","name_ja":"日本年金機構"},
     "doc_type":"Pension payment notice","title_ja":"国民年金保険料納付案内書","category":"pension","urgency":"pay",
     "summary":"Pay by the end of the month.","deadline":{"date":"2026-12-28","what":"Pay"},
     "amounts":[{"label":"December","yen":17510,"due":"2026-12-28"}],
     "steps":[{"title":"Pay","detail":"At a convenience store."}],"bring_items":[],
     "contact":{"office":null,"office_ja":null,"phone":"0570-05-1165","address_ja":null,"hours":null},
     "if_ignored":null,"key_terms":[{"ja":"年金","reading":"ねんきん (nenkin)","meaning":"pension"}],
     "counter_phrase":{"ja":"免除を申請したいです。","reading":"めんじょを しんせい したいです。","meaning":"I want to apply for an exemption."},
     "full_translation":"…","uncertain":[],"confidence":"high",
     "form_fields":[{"box_ja":"氏名","meaning":"Full name","what_to_write":"In katakana","example":"グエン バン アン"}]}
    """

    func testDecodesServerResponse() throws {
        let exp = try Explanation.decoder.decode(Explanation.self, from: Data(serverJSON.utf8))
        XCTAssertEqual(exp.urgency, .pay)
        XCTAssertEqual(exp.sender.nameJa, "日本年金機構")
        XCTAssertEqual(exp.totalYen, 17510)
        XCTAssertNotNil(exp.deadlineDate)
        XCTAssertNil(exp.contact.office)
        XCTAssertEqual(exp.formFields?.first?.boxJa, "氏名")
        XCTAssertEqual(exp.formFields?.first?.example, "グエン バン アン")
    }

    /// Letters saved before 1.2 have no form_fields key.
    func testDecodesWithoutFormFields() throws {
        var dict = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(serverJSON.utf8)) as? [String: Any])
        dict["form_fields"] = nil
        let exp = try Explanation.decoder.decode(Explanation.self, from: JSONSerialization.data(withJSONObject: dict))
        XCTAssertNil(exp.formFields)
    }

    func testRoundTripThroughLetterStorage() throws {
        let exp = try Explanation.decoder.decode(Explanation.self, from: Data(serverJSON.utf8))
        let data = try Explanation.encoder.encode(exp)
        XCTAssertEqual(try Explanation.decoder.decode(Explanation.self, from: data), exp)
    }

    func testSampleLetterEncodes() throws {
        let data = try Explanation.encoder.encode(SampleLetter.explanation)
        XCTAssertEqual(try Explanation.decoder.decode(Explanation.self, from: data), SampleLetter.explanation)
    }

    func testDeadlineDayParsingUsesTokyo() {
        XCTAssertNil(Explanation.parseDay("2026-13"))
        let date = Explanation.parseDay("2026-06-30")!
        XCTAssertEqual(Letter.daysLeft(until: date, now: Explanation.parseDay("2026-06-27")!), 3)
    }

    @MainActor
    func testAnalyticsNamesFitFirebaseLimits() {
        XCTAssertEqual(Analytics.firebaseName("scanCompleted"), "scan_completed")
        XCTAssertEqual(Analytics.firebaseName("result.action"), "result_action")
        XCTAssertLessThanOrEqual(Analytics.firebaseName(String(repeating: "a", count: 80)).count, 40)
        let params = Analytics.firebaseParameters(["readable": true, "text": String(repeating: "x", count: 300)])
        XCTAssertEqual(params["readable"] as? Int, 1)
        XCTAssertEqual((params["text"] as? String)?.count, 100)
    }

    @MainActor
    func testBuildType() {
        XCTAssertEqual(Analytics.BuildType.make(isDebug: true, isSimulator: false, isSandbox: false), .debug)
        XCTAssertEqual(Analytics.BuildType.make(isDebug: false, isSimulator: false, isSandbox: true), .testflight)
        XCTAssertEqual(Analytics.BuildType.make(isDebug: false, isSimulator: false, isSandbox: false), .appstore)
        XCTAssertFalse(Analytics.sends(isDebug: false, isSimulator: false, isTestFlight: true, forced: false))
    }

    func testLanguageGuess() {
        XCTAssertEqual(ExplainLanguage.guess(from: ["ja-JP", "vi-VN"]).code, "vi")
        XCTAssertEqual(ExplainLanguage.guess(from: ["zh-Hant-TW"]).code, "zh-Hant")
        XCTAssertEqual(ExplainLanguage.guess(from: ["zh-Hans-CN"]).code, "zh-Hans")
        XCTAssertEqual(ExplainLanguage.guess(from: ["pt-PT"]).code, "pt-BR")
        XCTAssertEqual(ExplainLanguage.guess(from: ["ja-JP"]).code, "en")
        XCTAssertEqual(Set(ExplainLanguage.all.map(\.code)).count, ExplainLanguage.all.count)
    }

    func testReviewPromptRules() {
        XCTAssertFalse(ReviewPrompt.allowed(explained: 1, promptedVersion: nil, currentVersion: "1.0", lastPrompt: nil))
        XCTAssertTrue(ReviewPrompt.allowed(explained: 2, promptedVersion: nil, currentVersion: "1.0", lastPrompt: nil))
        XCTAssertFalse(ReviewPrompt.allowed(explained: 5, promptedVersion: "1.0", currentVersion: "1.0", lastPrompt: nil))
        XCTAssertFalse(ReviewPrompt.allowed(explained: 5, promptedVersion: "0.9", currentVersion: "1.0", lastPrompt: .now))
        // Not right after "Not clear".
        XCTAssertFalse(ReviewPrompt.allowed(explained: 5, promptedVersion: nil, currentVersion: "1.0", lastPrompt: nil,
                                            lastNegative: .now.addingTimeInterval(-10 * 86_400)))
        XCTAssertTrue(ReviewPrompt.allowed(explained: 5, promptedVersion: nil, currentVersion: "1.0", lastPrompt: nil,
                                           lastNegative: .now.addingTimeInterval(-40 * 86_400)))
    }

    func testHeadlineAmountIsTheNextPayment() {
        var e = SampleLetter.explanation
        e.deadline.date = nil
        e.amounts = [.init(label: "1", yen: 18400, due: "2026-06-30"), .init(label: "2", yen: 18300, due: "2026-08-31")]
        let now = Explanation.parseDay("2026-07-10")!
        XCTAssertEqual(e.headlineAmount(now: now)?.yen, 18300)
        XCTAssertEqual(e.headlineAmount(now: Explanation.parseDay("2026-06-01")!)?.yen, 18400)
        // The amount due on the shown deadline wins.
        e.deadline.date = "2026-08-31"
        XCTAssertEqual(e.headlineAmount(now: Explanation.parseDay("2026-06-01")!)?.yen, 18300)
        e.deadline.date = nil
        e.amounts = [.init(label: "fee", yen: 3289, due: nil)]
        XCTAssertEqual(e.headlineAmount(now: now)?.yen, 3289)
    }

    func testSearchMatchesTitleSenderAndJapanese() {
        let e = SampleLetter.explanation
        XCTAssertTrue(Letter.matches(e, query: ""))
        XCTAssertTrue(Letter.matches(e, query: "RESIDENT"))
        XCTAssertTrue(Letter.matches(e, query: "shinjuku"))
        XCTAssertTrue(Letter.matches(e, query: "納税"))
        XCTAssertFalse(Letter.matches(e, query: "pension zzz"))
    }

    func testServerErrorsMapToWhatTheAppShows() {
        XCTAssertEqual(ExplainClient.map(status: 429, reason: "free_used_up"), .freeUsedUp)
        XCTAssertEqual(ExplainClient.map(status: 429, reason: "pro_fair_use"), .fairUse)
        XCTAssertEqual(ExplainClient.map(status: 429, reason: "pro_only"), .proOnly)
        XCTAssertEqual(ExplainClient.map(status: 422, reason: "refused"), .refused)
        XCTAssertEqual(ExplainClient.map(status: 401, reason: "app_check"), .server)
        XCTAssertEqual(ExplainClient.map(status: 503, reason: "model"), .server)
    }

    func testShareTextEndsWithLink() {
        XCTAssertTrue(ResultView.shareText(SampleLetter.explanation).contains("Tegami"))
    }
}

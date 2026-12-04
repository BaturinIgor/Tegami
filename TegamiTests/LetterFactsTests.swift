import XCTest
@testable import Tegami

final class LetterFactsTests: XCTestCase {
    private let tax = """
    令和８年度　特別区民税・都民税　納税通知書
    新宿区役所　税務課　（電話）０３－０００１－１２３４
    年税額　　７３，３００円
    第1期　令和8年6月30日　18,400円
    第4期　R9.1.31　¥18,300
    """

    func testReadsEraDatesAmountsAndPhones() {
        let f = LetterFacts(text: tax)
        XCTAssertEqual(f.dates.map(\.iso), ["2026-06-30", "2027-01-31"])
        XCTAssertEqual(f.yen, [73300, 18400, 18300])
        XCTAssertEqual(f.phones, ["03-0001-1234"])
        XCTAssertTrue(f.isReliable)
        XCTAssertTrue(f.promptHint.contains("令和8年6月30日 = 2026-06-30"))
    }

    func testDropsInventedFactsAndFillsPhone() {
        var e = SampleLetter.explanation
        e.urgency = .pay
        e.deadline.date = "2026-07-31"
        e.amounts = [.init(label: "a", yen: 18400, due: "2026-06-30"), .init(label: "b", yen: 99999, due: nil)]
        e.contact.phone = nil
        let checked = LetterFacts(text: tax).check(e)
        XCTAssertNil(checked.deadline.date)
        XCTAssertEqual(checked.amounts.map(\.yen), [18400])
        XCTAssertEqual(checked.amounts.first?.due, "2026-06-30")
        XCTAssertEqual(checked.contact.phone, "03-0001-1234")
    }

    func testDateWithoutEraIsReiwaButBirthDatesAreNot() {
        let water = """
        水道・下水道使用水量等のお知らせ　請求予定金額 3,289円
        お支払い方法 口座振替　振替予定日 5年 8月14日
        生年月日 昭和６３年１２月８日　交付 令和　8年　8月　1日
        """
        let f = LetterFacts(text: water)
        XCTAssertEqual(Set(f.dates.map(\.iso)), ["2023-08-14", "2026-08-01"])
    }

    private let scam = """
    【最終通告】未払い料金のお知らせ　民事訴訟管理センター
    令和8年12月8日までにご連絡がない場合、法的手続きに移行します。
    未払い料金 298,000円　至急、下記の個人名義口座へお振込みください。
    お問い合わせ 090-0000-3456
    """

    func testScamWordsOverrideTheModel() {
        var e = SampleLetter.explanation
        e.urgency = .pay
        e.isOfficial = true
        e.deadline.date = "2026-12-08"
        e.amounts = [.init(label: "fee", yen: 298000, due: "2026-12-08")]
        e.contact.phone = "090-0000-3456"
        let f = LetterFacts(text: scam)
        XCTAssertTrue(f.looksLikeScam)
        let checked = f.check(e)
        XCTAssertEqual(checked.urgency, .suspicious)
        XCTAssertFalse(checked.isOfficial)
        XCTAssertNil(checked.deadline.date)
        XCTAssertTrue(checked.steps.isEmpty)
        XCTAssertNil(checked.contact.phone)
        XCTAssertNil(checked.amounts.first?.due)
    }

    func testOfficialLettersAreNotScams() {
        XCTAssertFalse(LetterFacts(text: tax).looksLikeScam)
        XCTAssertFalse(LetterFacts(text: "納付書により、コンビニエンスストア、金融機関、またはスマートフォン決済アプリで納付してください。電話 03-0000-1234").looksLikeScam)
    }

    func testUnreadablePhotoChangesNothing() {
        let e = SampleLetter.explanation
        XCTAssertEqual(LetterFacts(text: "ぼやけ").check(e), e)
    }
}

final class NextDeadlineTests: XCTestCase {
    func testDaysLeftUsesTokyoDays() {
        let now = ISO8601DateFormatter().date(from: "2026-06-27T20:00:00Z")! // June 28, 05:00 in Tokyo
        let due = Explanation.parseDay("2026-06-30")!
        XCTAssertEqual(NextDeadline.daysLeft(until: due, now: now), 2)
    }

    func testSaveReportsChanges() {
        let value = NextDeadline(title: "t", what: nil, date: .now, isPayment: true, moreCount: 0)
        NextDeadline.save(nil)
        XCTAssertTrue(NextDeadline.save(value))
        XCTAssertFalse(NextDeadline.save(value))
        XCTAssertEqual(NextDeadline.load(), value)
        XCTAssertTrue(NextDeadline.save(nil))
    }
}

final class FileImportTests: XCTestCase {
    func testPDFPagesRenderUpToFour() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("letter.pdf")
        let a4 = CGRect(x: 0, y: 0, width: 595, height: 842)
        try UIGraphicsPDFRenderer(bounds: a4).writePDF(to: url) { ctx in
            for i in 1...5 {
                ctx.beginPage()
                ("第\(i)期 納付書" as NSString).draw(at: CGPoint(x: 72, y: 72), withAttributes: [.font: UIFont.systemFont(ofSize: 24)])
            }
        }
        let pages = FileImport.pages(from: [url])
        XCTAssertEqual(pages.count, 4)
        XCTAssertEqual(pages[0].size.height, 1800, accuracy: 1)
    }
}

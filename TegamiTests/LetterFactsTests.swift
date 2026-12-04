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

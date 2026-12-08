import XCTest
@testable import Tegami

final class LocalizationTests: XCTestCase {
    /// Every explanation language has an example letter, and translating it kept the facts.
    func testSampleLetterInEveryLanguage() {
        for lang in ExplainLanguage.all {
            XCTAssertTrue(SampleLetter.hasTranslation(lang.code), lang.code)
            let e = SampleLetter.explanation(in: lang.code)
            XCTAssertEqual(e.amounts.map(\.yen), SampleLetter.explanation.amounts.map(\.yen), lang.code)
            XCTAssertEqual(e.deadline.date, SampleLetter.explanation.deadline.date, lang.code)
            XCTAssertEqual(e.counterPhrase.ja, SampleLetter.explanation.counterPhrase.ja, lang.code)
            if lang.code != "en" { XCTAssertNotEqual(e.summary, SampleLetter.explanation.summary, lang.code) }
        }
    }

    /// A missing value ships the key name as the permission prompt, and App Review rejects the build.
    func testPurposeStringsAreText() throws {
        for lang in Bundle.main.localizations where lang != "Base" {
            let path = try XCTUnwrap(Bundle.main.path(forResource: lang, ofType: "lproj"), lang)
            let bundle = try XCTUnwrap(Bundle(path: path), lang)
            for key in ["NSCameraUsageDescription", "NSCalendarsWriteOnlyAccessUsageDescription"] {
                let text = bundle.localizedString(forKey: key, value: nil, table: "InfoPlist")
                XCTAssertNotEqual(text, key, "\(lang) \(key)")
            }
        }
    }

    func testAppIsLocalized() {
        for lang in ["vi", "zh-Hans", "zh-Hant", "ko", "pt-BR", "id", "th", "ne", "fil", "es",
                     "my", "si", "bn", "hi", "ur", "mn", "ru", "uk", "fr", "ja"] {
            XCTAssertTrue(Bundle.main.localizations.contains(lang), lang)
        }
    }
}

final class YenFormatTests: XCTestCase {
    /// "JPY 18,400" in some locales reads like a bank code: always the yen sign.
    func testYenUsesSign() {
        XCTAssertTrue(Explanation.formatYen(18_400).hasPrefix("¥"))
        XCTAssertFalse(Explanation.formatYen(18_400).contains("JP"))
        XCTAssertEqual(Explanation.formatYen(18_400), "¥18,400")
    }
}

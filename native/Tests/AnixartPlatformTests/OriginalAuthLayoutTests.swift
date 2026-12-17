import XCTest
@testable import AnixartPlatform
final class OriginalAuthLayoutTests: XCTestCase {
    func testObservedButtonOrderAndGeometry() {
        let buttons = OriginalAuthLayout.Entry.allCases
        XCTAssertEqual(buttons.map(\.rawValue), ["Яндекс","ВКонтакте","Telegram","Google","Почта или никнейм"])
        XCTAssertEqual(buttons.map { $0.frame.y }, [316,372,428,484,560])
        XCTAssertTrue(buttons.allSatisfy { $0.frame.height == 52 && $0.frame.width == 280 })
    }
}

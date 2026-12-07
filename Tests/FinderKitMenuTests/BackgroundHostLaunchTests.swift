import XCTest
@testable import FinderKitMenu

final class BackgroundHostLaunchTests: XCTestCase {
    func testFinderActionLaunchDoesNotActivateOrHideTheHost() {
        let configuration = BackgroundHostLaunch.configuration()
        XCTAssertFalse(configuration.activates)
        // Do not set hides=true: a new-file dialog must still be allowed to appear.
        XCTAssertFalse(configuration.hides)
        XCTAssertFalse(configuration.addsToRecentItems)
        XCTAssertFalse(configuration.createsNewApplicationInstance)
    }
}

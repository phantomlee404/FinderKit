import XCTest
@testable import FinderKitCore

final class ActionRequestTests: XCTestCase {
    func testRoundTripsEveryActionAndSpecialPath() throws {
        let path = "/tmp/中文 a'\"\n&?#%+$();.txt"
        for action in FinderAction.allCases {
            let request = ActionRequest(action: action, directory: URL(fileURLWithPath: path))
            let decoded = try ActionRequest(url: XCTUnwrap(request.url))
            XCTAssertEqual(decoded.action, action)
            XCTAssertEqual(decoded.directory.path, path)
        }
    }
    func testRejectsMalformedAndAmbiguousRequests() {
        let invalid = [
            "https://terminal?path=/tmp", "finderkit://delete?path=/tmp",
            "finderkit://terminal", "finderkit://terminal?path=relative",
            "finderkit://terminal?path=/tmp&path=/etc", "finderkit://terminal?path=/tmp&command=whoami",
            "finderkit://user@terminal?path=/tmp", "finderkit://terminal:80?path=/tmp",
            "finderkit://terminal/extra?path=/tmp", "finderkit://terminal?path=/tmp#fragment",
            "finderkit://terminal?path=%00/tmp", "finderkit://new-file?path="
        ]
        for string in invalid {
            XCTAssertThrowsError(try ActionRequest(url: URL(string: string)!), string)
        }
    }
}

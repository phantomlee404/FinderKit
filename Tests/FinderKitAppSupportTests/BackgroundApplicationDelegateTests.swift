import AppKit
import XCTest
@testable import FinderKitAppSupport

final class BackgroundApplicationDelegateTests: XCTestCase {
    func testColdURLLaunchNeverRequestsSettingsBeforeOrAfterDelivery() async {
        await MainActor.run {
            for urlArrivesFirst in [true, false] {
                var settingsRequests = 0
                var startupCalls = 0
                var handled: [URL] = []
                let delegate = BackgroundApplicationDelegate(didLaunch: { startupCalls += 1 },
                    showSettings: { settingsRequests += 1 }, handleURL: { handled.append($0) })
                let url = URL(string: "finderkit://terminal?path=/tmp")!
                let app = NSApplication.shared
                let launch = Notification(name: NSApplication.didFinishLaunchingNotification)
                if urlArrivesFirst { delegate.application(app, open: [url]) }
                delegate.applicationDidFinishLaunching(launch)
                if !urlArrivesFirst { delegate.application(app, open: [url]) }
                XCTAssertEqual(settingsRequests, 0)
                XCTAssertEqual(startupCalls, 1)
                XCTAssertEqual(handled, [url])
                XCTAssertFalse(delegate.applicationShouldOpenUntitledFile(app))
            }
        }
    }

    func testActionReceivedDuringLaunchWaitsUntilApplicationIsReady() async {
        await MainActor.run {
            var events: [String] = []
            let delegate = BackgroundApplicationDelegate(didLaunch: { events.append("ready") },
                showSettings: { events.append("settings") }, handleURL: { _ in events.append("action") })
            delegate.application(NSApplication.shared, open: [URL(string: "finderkit://new-file?path=/tmp")!])
            XCTAssertEqual(events, [])
            delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
            XCTAssertEqual(events, ["ready", "action"])
        }
    }

    func testNewFileURLDoesNotRequestSettings() async {
        await MainActor.run {
            var settingsRequests = 0
            var handled: [URL] = []
            let delegate = BackgroundApplicationDelegate(didLaunch: {},
                showSettings: { settingsRequests += 1 }, handleURL: { handled.append($0) })
            delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
            let url = URL(string: "finderkit://new-file?path=/tmp")!
            delegate.application(NSApplication.shared, open: [url])
            XCTAssertEqual(settingsRequests, 0)
            XCTAssertEqual(handled, [url])
        }
    }

    func testExplicitOpenAndReopenCanShowSettings() async {
        await MainActor.run {
            var settingsRequests = 0
            let delegate = BackgroundApplicationDelegate(didLaunch: {},
                showSettings: { settingsRequests += 1 }, handleURL: { _ in })
            let app = NSApplication.shared
            XCTAssertTrue(delegate.applicationShouldOpenUntitledFile(app))
            XCTAssertTrue(delegate.applicationOpenUntitledFile(app))
            XCTAssertEqual(settingsRequests, 1)
            XCTAssertFalse(delegate.applicationShouldHandleReopen(app, hasVisibleWindows: false))
            XCTAssertEqual(settingsRequests, 2)
        }
    }

    func testClosingSettingsDoesNotTerminateBackgroundApp() async {
        await MainActor.run {
            let delegate = BackgroundApplicationDelegate(didLaunch: {}, showSettings: {}, handleURL: { _ in })
            XCTAssertFalse(delegate.applicationShouldTerminateAfterLastWindowClosed(NSApplication.shared))
        }
    }
}

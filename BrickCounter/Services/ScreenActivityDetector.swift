import Foundation
import AppKit
import IOKit.pwr_mgt

enum ScreenState {
    case active
    case locked
    case sleeping
}

protocol ScreenActivityDelegate: AnyObject {
    func screenDidBecomeActive()
    func screenDidBecomeInactive()
}

class ScreenActivityDetector {
    weak var delegate: ScreenActivityDelegate?
    private(set) var currentState: ScreenState = .active

    init() {
        setupNotifications()
    }

    private func setupNotifications() {
        let center = DistributedNotificationCenter.default()

        center.addObserver(
            self,
            selector: #selector(screenDidLock),
            name: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil
        )

        center.addObserver(
            self,
            selector: #selector(screenDidUnlock),
            name: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil
        )

        let workspace = NSWorkspace.shared.notificationCenter

        workspace.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )

        workspace.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )

        workspace.addObserver(
            self,
            selector: #selector(screensDidSleep),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )

        workspace.addObserver(
            self,
            selector: #selector(screensDidWake),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
    }

    @objc private func screenDidLock() {
        currentState = .locked
        delegate?.screenDidBecomeInactive()
    }

    @objc private func screenDidUnlock() {
        currentState = .active
        delegate?.screenDidBecomeActive()
    }

    @objc private func systemWillSleep() {
        currentState = .sleeping
        delegate?.screenDidBecomeInactive()
    }

    @objc private func systemDidWake() {
        currentState = .active
        delegate?.screenDidBecomeActive()
    }

    @objc private func screensDidSleep() {
        currentState = .sleeping
        delegate?.screenDidBecomeInactive()
    }

    @objc private func screensDidWake() {
        currentState = .active
        delegate?.screenDidBecomeActive()
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
}

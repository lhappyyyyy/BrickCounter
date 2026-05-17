import Foundation
import AppKit

/// Detects user input activity (mouse movement, keyboard input)
/// to determine if user is actively working or slacking
class InputActivityDetector {
    enum ActivityState {
        case active    // Mouse/keyboard input detected recently
        case idle      // No input for a while = moyu!
    }

    private(set) var state: ActivityState = .active
    private var lastInputTime: Date = Date()
    private var checkTimer: Timer?
    private var mouseMonitor: Any?
    private var keyMonitor: Any?

    /// How many seconds of no input before considered "moyu"
    var idleThreshold: TimeInterval = 5 // 5 seconds for testing (production: 120)

    var onStateChanged: ((ActivityState) -> Void)?

    init() {
        startMonitoring()
        startCheckTimer()
    }

    private func startMonitoring() {
        // Monitor global mouse movement
        mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] _ in
            self?.registerInput()
        }

        // Monitor global keyboard
        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] _ in
            self?.registerInput()
        }

        // Also monitor local events (when our app is focused)
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .keyDown]) { [weak self] event in
            self?.registerInput()
            return event
        }
    }

    private func registerInput() {
        lastInputTime = Date()
        if state != .active {
            state = .active
            onStateChanged?(.active)
        }
    }

    private func startCheckTimer() {
        checkTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.checkIdleState()
        }
    }

    private func checkIdleState() {
        let idleDuration = Date().timeIntervalSince(lastInputTime)
        if idleDuration >= idleThreshold && state != .idle {
            state = .idle
            onStateChanged?(.idle)
        }
    }

    /// How long the user has been idle in seconds (0 if active)
    var currentIdleDuration: TimeInterval {
        if state == .idle {
            return Date().timeIntervalSince(lastInputTime)
        }
        return 0
    }

    deinit {
        checkTimer?.invalidate()
        if let monitor = mouseMonitor {
            NSEvent.removeMonitor(monitor)
        }
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var sessionManager: WorkSessionManager!
    private var screenDetector: ScreenActivityDetector!
    private var inputDetector: InputActivityDetector!
    private var copyWriter: CopyWriter!
    private var dailyRecordStore: DailyRecordStore!
    private var displayTimer: Timer?
    private var persistTimer: Timer?
    private var dayBoundaryTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon, make it a menu bar only app
        NSApplication.shared.setActivationPolicy(.accessory)

        setupServices()
        setupStatusItem()
        setupPopover()
        startDisplayTimer()
        startPersistTimer()
        scheduleDayBoundaryCheck()
    }

    // MARK: - Setup

    private func setupServices() {
        let calculator = loadCalculatorFromDefaults()
        sessionManager = WorkSessionManager(calculator: calculator)
        copyWriter = CopyWriter(snarkLevel: 0.8, nightEncouragement: true)
        dailyRecordStore = DailyRecordStore()

        // Try to restore today's session (archive stale session first)
        if UserDefaults.standard.double(forKey: "salary_amount") > 0 {
            archiveStaleSessionIfNeeded()
            sessionManager.restoreIfToday()
        }

        // Screen lock/wake detection
        screenDetector = ScreenActivityDetector()
        screenDetector.delegate = self

        // Input activity detection (moyu vs working)
        inputDetector = InputActivityDetector()
        inputDetector.idleThreshold = 5 // 5 seconds for testing (production: 120)
        inputDetector.onStateChanged = { [weak self] state in
            DispatchQueue.main.async {
                self?.handleInputStateChange(state)
            }
        }

        // Auto-start day if configured and screen is active
        if UserDefaults.standard.double(forKey: "salary_amount") > 0 && sessionManager.state == .idle {
            if screenDetector.currentState == .active {
                sessionManager.startDay()
            }
        }
    }

    private func handleInputStateChange(_ state: InputActivityDetector.ActivityState) {
        switch state {
        case .active:
            sessionManager.onInputActive()
        case .idle:
            sessionManager.onInputIdle()
        }
    }

    // MARK: - Status Bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = MenuBarFormatter.format(state: .idle, manager: nil)
            button.action = #selector(togglePopover)
            button.target = self
        }
    }

    private func startDisplayTimer() {
        displayTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.updateMenuBarDisplay()
        }
    }

    private func updateMenuBarDisplay() {
        let title = MenuBarFormatter.format(state: sessionManager.state, manager: sessionManager)
        statusItem.button?.title = title
    }

    // MARK: - Popover

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 350, height: 560)
        popover.behavior = .transient

        let hasConfig = UserDefaults.standard.double(forKey: "salary_amount") > 0
        if hasConfig {
            showMainView()
        } else {
            showOnboarding()
        }
    }

    private func showMainView() {
        popover.contentViewController = NSHostingController(
            rootView: PopoverMainView(
                sessionManager: sessionManager,
                copyWriter: copyWriter,
                dailyRecordStore: dailyRecordStore,
                onReset: { [weak self] in
                    self?.resetConfig()
                }
            )
        )
    }

    private func showOnboarding() {
        popover.contentViewController = NSHostingController(
            rootView: OnboardingView { [weak self] salaryType, amount, workDays, standardHours in
                self?.completeOnboarding(
                    salaryType: salaryType,
                    amount: amount,
                    workDays: workDays,
                    standardHours: standardHours
                )
            }
        )
    }

    private func completeOnboarding(salaryType: SalaryType, amount: Double, workDays: Int, standardHours: Double) {
        UserDefaults.standard.set(salaryType.rawValue, forKey: "salary_type")
        UserDefaults.standard.set(amount, forKey: "salary_amount")
        UserDefaults.standard.set(workDays, forKey: "work_days")
        UserDefaults.standard.set(standardHours, forKey: "standard_hours")

        let calculator = SalaryCalculator(
            salaryType: salaryType,
            amount: amount,
            workDaysPerMonth: workDays,
            standardHours: standardHours
        )
        sessionManager.updateCalculator(calculator)
        sessionManager.startDay()
        showMainView()
    }

    private func resetConfig() {
        UserDefaults.standard.removeObject(forKey: "salary_amount")
        sessionManager.resetForNewDay()
        showOnboarding()
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    // MARK: - Persistence (auto-save every 30s)

    private func startPersistTimer() {
        persistTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.sessionManager.persist()
            // Also archive current day to prevent data loss on crash
            if self.sessionManager.state != .idle {
                self.dailyRecordStore.archive(self.sessionManager.createDailyRecord())
            }
        }
    }

    // MARK: - Day Boundary (5:00 AM reset)

    private func scheduleDayBoundaryCheck() {
        // Check every 60 seconds if we crossed the day boundary
        dayBoundaryTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.checkDayBoundary()
        }
    }

    private func checkDayBoundary() {
        let calendar = Calendar.current
        let now = Date()
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)

        // At 5:00 AM, archive and reset for new day
        if hour == 5 && minute == 0 && sessionManager.state != .idle {
            dailyRecordStore.archive(sessionManager.createDailyRecord())
            sessionManager.endDay()
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.sessionManager.resetForNewDay()
            }
        }
    }

    /// Archive a stale (non-today) session before it gets cleared by restoreIfToday
    private func archiveStaleSessionIfNeeded() {
        let defaults = UserDefaults.standard
        guard let startTimestamp = defaults.object(forKey: "session_day_start") as? TimeInterval else { return }

        let startDate = Date(timeIntervalSince1970: startTimestamp)
        let today = DailyRecordStore.dateString(for: Date())
        let sessionDay = DailyRecordStore.dateString(for: startDate)

        if sessionDay != today {
            // Stale session from a previous day — archive it before clearing
            let record = DailyRecord(
                dateString: sessionDay,
                workEarnings: defaults.double(forKey: "session_work_earnings"),
                moyuEarnings: defaults.double(forKey: "session_moyu_earnings"),
                capitalistProfit: defaults.double(forKey: "session_capitalist_profit"),
                workSeconds: defaults.integer(forKey: "session_work_seconds"),
                moyuSeconds: defaults.integer(forKey: "session_moyu_seconds"),
                totalElapsedSeconds: defaults.integer(forKey: "session_elapsed"),
                brickLevel: 1,
                fishLevel: 1,
                dailyWage: loadCalculatorFromDefaults().dailyWage
            )
            if record.totalEarnings > 0 {
                dailyRecordStore.archive(record)
            }
        }
    }


    // MARK: - Config

    private func loadCalculatorFromDefaults() -> SalaryCalculator {
        let typeRaw = UserDefaults.standard.string(forKey: "salary_type") ?? "monthly"
        let amount = UserDefaults.standard.double(forKey: "salary_amount")
        let workDays = UserDefaults.standard.integer(forKey: "work_days")
        let hours = UserDefaults.standard.double(forKey: "standard_hours")

        return SalaryCalculator(
            salaryType: SalaryType(rawValue: typeRaw) ?? .monthly,
            amount: amount > 0 ? amount : 15000,
            workDaysPerMonth: workDays > 0 ? workDays : 22,
            standardHours: hours > 0 ? hours : 8
        )
    }
}

// MARK: - Screen Activity Delegate

extension AppDelegate: ScreenActivityDelegate {
    func screenDidBecomeActive() {
        sessionManager.onScreenUnlocked()
    }

    func screenDidBecomeInactive() {
        sessionManager.onScreenLocked()
    }
}

import Foundation

enum WorkState: Equatable {
    case idle       // Not started today
    case working    // Screen on + input = 搬砖
    case moyu       // Screen on + no input OR screen locked within work time = 摸鱼
    case overtime   // Beyond standard hours + screen on = 免费加班
    case paused     // Beyond standard hours + screen locked = 下班了
    case finished   // Day settled
}

@Observable
class WorkSessionManager {
    // MARK: - Public State

    private(set) var state: WorkState = .idle

    // Earnings
    private(set) var workEarnings: Double = 0
    private(set) var moyuEarnings: Double = 0
    private(set) var capitalistProfit: Double = 0

    // Time tracking
    private(set) var totalElapsedSeconds: Int = 0   // Total time since day started
    private(set) var workSeconds: Int = 0           // Time spent working (input active)
    private(set) var moyuSeconds: Int = 0           // Time spent moyu (no input or locked in work time)

    var totalEarnings: Double { workEarnings + moyuEarnings }
    var isOvertime: Bool { totalElapsedSeconds >= calculator.standardSeconds }
    var isWithinWorkTime: Bool { totalElapsedSeconds < calculator.standardSeconds }

    // Calculator
    private(set) var calculator: SalaryCalculator

    // Level calculations (based on ratio to daily wage)
    var brickRatio: Double { workEarnings / max(calculator.dailyWage, 1) }
    var fishRatio: Double { moyuEarnings / max(calculator.dailyWage, 1) }
    var totalRatio: Double { totalEarnings / max(calculator.dailyWage, 1) }

    var brickLevel: BrickLevel { BrickLevel.from(ratio: brickRatio) }
    var fishLevel: FishLevel { FishLevel.from(ratio: fishRatio) }

    var currentEarnings: EarningsResult {
        EarningsResult(
            personalEarnings: totalEarnings,
            capitalistProfit: capitalistProfit,
            isOvertime: isOvertime,
            workedSeconds: totalElapsedSeconds,
            overtimeSeconds: max(0, totalElapsedSeconds - calculator.standardSeconds)
        )
    }

    // MARK: - Private

    private var dayStartTime: Date?
    private var timer: Timer?
    private var lastTickTime: Date?
    private var screenIsLocked: Bool = false
    private var inputIsActive: Bool = true
    private var elapsedAccumulator: Double = 0
    private var workAccumulator: Double = 0
    private var moyuAccumulator: Double = 0

    // MARK: - Init

    init(calculator: SalaryCalculator) {
        self.calculator = calculator
    }

    func updateCalculator(_ calculator: SalaryCalculator) {
        self.calculator = calculator
    }

    // MARK: - Day Lifecycle

    /// Called when first screen activity of the day is detected
    func startDay() {
        guard state == .idle else { return }
        dayStartTime = Date()
        lastTickTime = Date()
        state = .working
        startTimer()
        persist()
    }

    /// Auto-called at day boundary (5:00 AM) or manual "收工"
    func endDay() {
        stopTimer()
        state = .finished
        persist()
    }

    /// Reset for new day
    func resetForNewDay() {
        stopTimer()
        state = .idle
        workEarnings = 0
        moyuEarnings = 0
        capitalistProfit = 0
        totalElapsedSeconds = 0
        workSeconds = 0
        moyuSeconds = 0
        dayStartTime = nil
        lastTickTime = nil
        screenIsLocked = false
        inputIsActive = true
        clearPersistence()
    }

    // MARK: - Input State Changes

    /// Called when keyboard/mouse activity detected
    func onInputActive() {
        inputIsActive = true
        recalculateState()
    }

    /// Called when no input for threshold duration
    func onInputIdle() {
        inputIsActive = false
        recalculateState()
    }

    /// Called when screen locks
    func onScreenLocked() {
        screenIsLocked = true
        recalculateState()
    }

    /// Called when screen unlocks
    func onScreenUnlocked() {
        screenIsLocked = false
        inputIsActive = true  // unlocking = input

        // If day hasn't started yet, start it
        if state == .idle {
            startDay()
            return
        }

        // If was paused (overtime + locked), resume to overtime
        if state == .paused {
            lastTickTime = Date()
            startTimer()
        }

        recalculateState()
    }

    // MARK: - State Machine

    private func recalculateState() {
        guard state != .idle && state != .finished else { return }

        if isWithinWorkTime {
            // WITHIN WORK TIME: everything counts (搬砖 or 摸鱼)
            if screenIsLocked || !inputIsActive {
                state = .moyu
            } else {
                state = .working
            }
        } else {
            // OVERTIME: screen on = 超时, screen locked = 暂停
            if screenIsLocked {
                state = .paused
                stopTimer()
            } else {
                state = .overtime
                if timer == nil {
                    lastTickTime = Date()
                    startTimer()
                }
            }
        }
    }

    // MARK: - Timer

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard let last = lastTickTime else {
            lastTickTime = Date()
            return
        }

        let now = Date()
        let delta = now.timeIntervalSince(last)
        lastTickTime = now

        // Accumulate fractional seconds and convert to integer when >= 1
        elapsedAccumulator += delta
        let wholeSeconds = Int(elapsedAccumulator)
        if wholeSeconds > 0 {
            totalElapsedSeconds += wholeSeconds
            elapsedAccumulator -= Double(wholeSeconds)
        }

        // Check if we just crossed into overtime
        if !isWithinWorkTime && (state == .working || state == .moyu) {
            recalculateState()
            return
        }

        // Accumulate earnings based on state
        let earned = delta * calculator.perSecondRate

        switch state {
        case .working:
            workEarnings += earned
            workAccumulator += delta
            let ws = Int(workAccumulator)
            if ws > 0 { workSeconds += ws; workAccumulator -= Double(ws) }
        case .moyu:
            moyuEarnings += earned
            moyuAccumulator += delta
            let ms = Int(moyuAccumulator)
            if ms > 0 { moyuSeconds += ms; moyuAccumulator -= Double(ms) }
        case .overtime:
            capitalistProfit += earned
        default:
            break
        }
    }

    // MARK: - Persistence (UserDefaults)

    func persist() {
        let defaults = UserDefaults.standard
        defaults.set(Date().timeIntervalSince1970, forKey: "session_day_start")
        defaults.set(workEarnings, forKey: "session_work_earnings")
        defaults.set(moyuEarnings, forKey: "session_moyu_earnings")
        defaults.set(capitalistProfit, forKey: "session_capitalist_profit")
        defaults.set(totalElapsedSeconds, forKey: "session_elapsed")
        defaults.set(workSeconds, forKey: "session_work_seconds")
        defaults.set(moyuSeconds, forKey: "session_moyu_seconds")
    }

    func restoreIfToday() {
        let defaults = UserDefaults.standard
        guard let startTimestamp = defaults.object(forKey: "session_day_start") as? TimeInterval else { return }

        let startDate = Date(timeIntervalSince1970: startTimestamp)
        let calendar = Calendar.current

        // Check if the saved session is from "today" (using 5:00 AM as day boundary)
        let now = Date()
        let fiveAM = calendar.date(bySettingHour: 5, minute: 0, second: 0, of: now) ?? now
        let sessionIsToday: Bool
        if now >= fiveAM {
            sessionIsToday = startDate >= fiveAM
        } else {
            // Before 5am today, "today" started at yesterday's 5am
            let yesterdayFiveAM = calendar.date(byAdding: .day, value: -1, to: fiveAM) ?? fiveAM
            sessionIsToday = startDate >= yesterdayFiveAM
        }

        if sessionIsToday {
            dayStartTime = startDate
            workEarnings = defaults.double(forKey: "session_work_earnings")
            moyuEarnings = defaults.double(forKey: "session_moyu_earnings")
            capitalistProfit = defaults.double(forKey: "session_capitalist_profit")
            totalElapsedSeconds = defaults.integer(forKey: "session_elapsed")
            workSeconds = defaults.integer(forKey: "session_work_seconds")
            moyuSeconds = defaults.integer(forKey: "session_moyu_seconds")

            // Resume
            lastTickTime = Date()
            state = .working
            startTimer()
            recalculateState()
        } else {
            // Old session, reset
            clearPersistence()
        }
    }

    func createDailyRecord() -> DailyRecord {
        DailyRecord(
            dateString: DailyRecordStore.dateString(for: Date()),
            workEarnings: workEarnings,
            moyuEarnings: moyuEarnings,
            capitalistProfit: capitalistProfit,
            workSeconds: workSeconds,
            moyuSeconds: moyuSeconds,
            totalElapsedSeconds: totalElapsedSeconds,
            brickLevel: brickLevel.rawValue,
            fishLevel: fishLevel.rawValue,
            dailyWage: calculator.dailyWage
        )
    }

    private func clearPersistence() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "session_day_start")
        defaults.removeObject(forKey: "session_work_earnings")
        defaults.removeObject(forKey: "session_moyu_earnings")
        defaults.removeObject(forKey: "session_capitalist_profit")
        defaults.removeObject(forKey: "session_elapsed")
        defaults.removeObject(forKey: "session_work_seconds")
        defaults.removeObject(forKey: "session_moyu_seconds")
    }
}

// MARK: - Brick Level

enum BrickLevel: Int, CaseIterable {
    case mud = 1, iron, copper, silver, gold, diamond, king

    var name: String {
        switch self {
        case .mud: return "泥砖"
        case .iron: return "铁砖"
        case .copper: return "铜砖"
        case .silver: return "银砖"
        case .gold: return "金砖"
        case .diamond: return "钻石砖"
        case .king: return "王者砖"
        }
    }

    var icon: String { "🧱" }

    static func from(ratio: Double) -> BrickLevel {
        switch ratio {
        case 0.85...: return .king
        case 0.70..<0.85: return .diamond
        case 0.55..<0.70: return .gold
        case 0.40..<0.55: return .silver
        case 0.25..<0.40: return .copper
        case 0.10..<0.25: return .iron
        default: return .mud
        }
    }
}

// MARK: - Fish Level

enum FishLevel: Int, CaseIterable {
    case sardine = 1, clownfish, puffer, dolphin, shark, whale

    var name: String {
        switch self {
        case .sardine: return "沙丁鱼"
        case .clownfish: return "小丑鱼"
        case .puffer: return "河豚"
        case .dolphin: return "海豚"
        case .shark: return "鲨鱼"
        case .whale: return "鲸鱼"
        }
    }

    var icon: String {
        switch self {
        case .sardine: return "🐟"
        case .clownfish: return "🐠"
        case .puffer: return "🐡"
        case .dolphin: return "🐬"
        case .shark: return "🦈"
        case .whale: return "🐋"
        }
    }

    static func from(ratio: Double) -> FishLevel {
        switch ratio {
        case 0.60...: return .whale
        case 0.40..<0.60: return .shark
        case 0.25..<0.40: return .dolphin
        case 0.15..<0.25: return .puffer
        case 0.05..<0.15: return .clownfish
        default: return .sardine
        }
    }
}

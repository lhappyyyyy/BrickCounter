import SwiftUI

// MARK: - State Theme

struct StateTheme {
    let accent: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let cardBg: Color
    let cardBorder: Color
    let barFill: Color
    let barTrack: Color

    // 搬砖: 白色毛玻璃 + 黑字
    static let working = StateTheme(
        accent: Color.black.opacity(0.85),
        textPrimary: Color.black.opacity(0.85),
        textSecondary: Color.black.opacity(0.6),
        textTertiary: Color.black.opacity(0.42),
        cardBg: Color.black.opacity(0.03),
        cardBorder: Color.black.opacity(0.06),
        barFill: Color.black.opacity(0.3),
        barTrack: Color.black.opacity(0.06)
    )

    // 摸鱼: Facebook蓝
    static let facebookBlue = Color(red: 24/255, green: 119/255, blue: 242/255)
    static let moyu = StateTheme(
        accent: facebookBlue,
        textPrimary: Color.black.opacity(0.8),
        textSecondary: Color.black.opacity(0.55),
        textTertiary: Color.black.opacity(0.4),
        cardBg: facebookBlue.opacity(0.05),
        cardBorder: facebookBlue.opacity(0.12),
        barFill: facebookBlue.opacity(0.6),
        barTrack: facebookBlue.opacity(0.1)
    )

    // 加班: 红色警戒
    static let danger = Color(red: 220/255, green: 38/255, blue: 38/255)
    static let overtime = StateTheme(
        accent: danger,
        textPrimary: danger,
        textSecondary: Color.black.opacity(0.6),
        textTertiary: Color.black.opacity(0.42),
        cardBg: danger.opacity(0.05),
        cardBorder: danger.opacity(0.15),
        barFill: danger,
        barTrack: danger.opacity(0.12)
    )

    // 空闲/完成
    static let idle = StateTheme(
        accent: Color.black.opacity(0.5),
        textPrimary: Color.black.opacity(0.75),
        textSecondary: Color.black.opacity(0.55),
        textTertiary: Color.black.opacity(0.38),
        cardBg: Color.black.opacity(0.03),
        cardBorder: Color.black.opacity(0.05),
        barFill: Color.black.opacity(0.2),
        barTrack: Color.black.opacity(0.05)
    )
}

// MARK: - Main View

struct PopoverMainView: View {
    var sessionManager: WorkSessionManager
    var copyWriter: CopyWriter
    var dailyRecordStore: DailyRecordStore
    var onReset: (() -> Void)?

    @State private var copyText: String = ""
    @State private var copyTimer: Timer?
    @State private var showLevelUp: Bool = false
    @State private var levelUpText: String = ""
    @State private var lastBrickLevel: Int = 0
    @State private var lastFishLevel: Int = 0
    @State private var statsPeriod: StatsPeriod = .week
    @State private var showResetConfirm: Bool = false
    @State private var showQuitConfirm: Bool = false

    private var isMoyu: Bool { sessionManager.state == .moyu }
    private var isOvertime: Bool { sessionManager.isOvertime }

    private var heroLabel: String {
        isOvertime ? "资本家盈利" : "今日收入"
    }

    private var heroAmount: Double {
        isOvertime ? sessionManager.capitalistProfit : sessionManager.totalEarnings
    }

    private var theme: StateTheme {
        switch sessionManager.state {
        case .working: return .working
        case .moyu, .paused: return .moyu
        case .overtime: return .overtime
        case .idle, .finished: return .idle
        }
    }

    var body: some View {
        ZStack {
            // State-tinted background
            bgLayer

            VStack(spacing: 0) {
                header
                Divider()
                if showLevelRules {
                    levelRulesPanel
                } else {
                    scroll
                }
                Divider()
                footer
            }

            if showLevelUp { toast }
        }
        .frame(width: 350, height: 560)
        .onAppear {
            refreshCopy()
            startCopyTimer()
            lastBrickLevel = sessionManager.brickLevel.rawValue
            lastFishLevel = sessionManager.fishLevel.rawValue
        }
        .onDisappear { copyTimer?.invalidate() }
    }

    // MARK: - Background

    private var bgLayer: some View {
        ZStack {
            // Base frosted glass
            Rectangle().fill(.ultraThinMaterial)

            // State tint overlay
            switch sessionManager.state {
            case .moyu, .paused:
                LinearGradient(
                    colors: [StateTheme.facebookBlue.opacity(0.08), StateTheme.facebookBlue.opacity(0.02)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            case .overtime:
                ZStack {
                    LinearGradient(
                        colors: [StateTheme.danger.opacity(0.12), StateTheme.danger.opacity(0.04)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    // Inner glow for overtime
                    RoundedRectangle(cornerRadius: 0)
                        .strokeBorder(StateTheme.danger.opacity(0.3), lineWidth: 2)
                }
            default:
                Color.clear
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            Text(stateEmoji).font(.system(size: 16))

            VStack(alignment: .leading, spacing: 1) {
                Text("搬砖计")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.textPrimary)
                Text(stateSubtitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
            }

            Spacer()

            HStack(spacing: 4) {
                tag(sessionManager.brickLevel.name)
                tag(sessionManager.fishLevel.name)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(theme.accent)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(theme.accent.opacity(0.1), in: Capsule())
    }

    // MARK: - Scroll

    private var scroll: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 10) {
                hero
                pockets
                goalAndCopy
                statistics
            }
            .padding(14)
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                if isOvertime {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(StateTheme.danger)
                            .frame(width: 7, height: 7)
                            .shadow(color: StateTheme.danger.opacity(0.6), radius: 4)
                        Text("资本家盈利")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(StateTheme.danger.opacity(0.8))
                    }
                } else {
                    Text(heroLabel)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(theme.textSecondary)
                }

                Text(TimeFormatter.formatCurrency(heroAmount))
                    .font(.system(size: 46, weight: .black, design: .rounded))
                    .foregroundStyle(theme.accent)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .shadow(color: isOvertime ? StateTheme.danger.opacity(0.4) : Color.clear, radius: isOvertime ? 16 : 0)
                    .contentTransition(.numericText())

                if isOvertime {
                    Text("💸 已白送 \(TimeFormatter.formatDuration(seconds: max(0, sessionManager.totalElapsedSeconds - sessionManager.calculator.standardSeconds)))")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(StateTheme.danger.opacity(0.7))
                }
            }

            bar(value: min(1.0, sessionManager.totalRatio),
                leftText: "\(Int(min(1.0, sessionManager.totalRatio) * 100))% 日薪",
                rightText: TimeFormatter.formatDuration(seconds: sessionManager.totalElapsedSeconds))
        }
        .padding(14)
        .background(card)
    }

    // MARK: - Pockets

    @State private var beating: Bool = false
    @State private var beatTimer: Timer?

    private var pockets: some View {
        HStack(spacing: 8) {
            pocket(icon: "🧱", label: "搬砖", amount: sessionManager.workEarnings, color: .black.opacity(0.8))
                .scaleEffect(sessionManager.state == .working && beating ? 1.06 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.4), value: beating)
            pocket(icon: sessionManager.fishLevel.icon, label: "摸鱼", amount: sessionManager.moyuEarnings, color: StateTheme.facebookBlue)
                .scaleEffect(isMoyu && beating ? 1.06 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.4), value: beating)
        }
        .onAppear { startBeat() }
        .onChange(of: sessionManager.state) { _, _ in startBeat() }
        .onDisappear { beatTimer?.invalidate() }
    }

    private func startBeat() {
        beatTimer?.invalidate()
        beating = false
        // Only beat when actively working or moyu
        guard sessionManager.state == .working || sessionManager.state == .moyu else { return }
        beatTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            beating = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { beating = false }
        }
    }

    private func pocket(icon: String, label: String, amount: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                Text(icon).font(.system(size: 11))
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(color.opacity(0.5))
            }
            Text(TimeFormatter.formatCurrency(amount))
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.04))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(color.opacity(0.1), lineWidth: 0.5))
        )
    }

    // MARK: - Goal + Copy (merged)

    private var goalAndCopy: some View {
        let sorted = copyWriter.targets.sorted { $0.price > $1.price }
        let g = sorted.first ?? PurchaseTarget(name: "Switch 2", price: 2500, icon: "🎮")
        let dw = sessionManager.calculator.dailyWage
        let earned = sessionManager.totalEarnings
        let remaining = max(0, g.price - earned)
        let pct = min(1.0, earned / g.price)
        let daysLeft = max(0, Int(ceil(g.price / max(dw, 1))) - max(1, Int(ceil(earned / max(dw, 1)))))

        return HStack(alignment: .top, spacing: 10) {
            Text(g.icon).font(.system(size: 18))

            VStack(alignment: .leading, spacing: 6) {
                // Goal narrative
                HStack(spacing: 0) {
                    Text("距离 \(g.name) 还差 ")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(theme.textPrimary)
                    Text(TimeFormatter.formatCurrency(remaining))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.accent)
                        .minimumScaleFactor(0.7)
                }

                Text("再搬 \(daysLeft) 天 · \(Int(pct * 100))%")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(theme.textTertiary)

                // Progress bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2).fill(theme.barTrack)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(theme.barFill)
                            .frame(width: geo.size.width * pct)
                    }
                }
                .frame(height: 3)

                // Snarky copy
                Text(copyText)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textTertiary)
                    .italic()
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(card)
        .onTapGesture { refreshCopy() }
    }

    // MARK: - Statistics

    private var statistics: some View {
        VStack(spacing: 8) {
            Picker("", selection: $statsPeriod) {
                ForEach(StatsPeriod.allCases, id: \.self) { period in
                    Text(period.rawValue).tag(period)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 140)

            let summary = dailyRecordStore.summary(for: statsPeriod)
            HStack(spacing: 6) {
                statCard(icon: "🧱", label: "搬砖", value: summary.workEarnings, color: .black.opacity(0.8))
                statCard(icon: "🐟", label: "摸鱼", value: summary.moyuEarnings, color: StateTheme.facebookBlue)
                statCard(icon: "💸", label: "白送", value: summary.capitalistProfit, color: StateTheme.danger)
            }

        }
        .padding(10)
        .background(card)
    }

    private func statCard(icon: String, label: String, value: Double, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(icon).font(.system(size: 12))
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(color.opacity(0.6))
            Text(TimeFormatter.formatCurrency(value))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(color.opacity(0.04))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(color.opacity(0.1), lineWidth: 0.5))
        )
    }

    // MARK: - Level Rules

    @State private var showLevelRules: Bool = false

    private var levelRulesPanel: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 12) {
                levelTable(
                    title: "🧱 搬砖等级",
                    color: .black.opacity(0.8),
                    levels: [
                        ("🧱", "泥砖", "<10%"),
                        ("🧱", "铁砖", "10-25%"),
                        ("🧱", "铜砖", "25-40%"),
                        ("🧱", "银砖", "40-55%"),
                        ("🧱", "金砖", "55-70%"),
                        ("🧱", "钻石砖", "70-85%"),
                        ("🧱", "王者砖", "85%+"),
                    ],
                    currentLevel: sessionManager.brickLevel.rawValue
                )
                levelTable(
                    title: "🐟 摸鱼等级",
                    color: StateTheme.facebookBlue,
                    levels: [
                        ("🐟", "沙丁鱼", "<5%"),
                        ("🐠", "小丑鱼", "5-15%"),
                        ("🐡", "河豚", "15-25%"),
                        ("🐬", "海豚", "25-40%"),
                        ("🦈", "鲨鱼", "40-60%"),
                        ("🐋", "鲸鱼", "60%+"),
                    ],
                    currentLevel: sessionManager.fishLevel.rawValue
                )

                Text("比例 = 对应时长 ÷ 标准工时")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }
            .padding(14)
        }
    }

    private func levelTable(title: String, color: Color, levels: [(String, String, String)], currentLevel: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(color)

            ForEach(Array(levels.enumerated()), id: \.offset) { idx, level in
                let isCurrent = idx + 1 == currentLevel
                HStack(spacing: 6) {
                    Text(level.0).font(.system(size: 10))
                    Text(level.1)
                        .font(.system(size: 10, weight: isCurrent ? .bold : .regular))
                        .foregroundStyle(isCurrent ? color : theme.textSecondary)
                    Spacer()
                    Text(level.2)
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(theme.textTertiary)
                    if isCurrent {
                        Text("← 当前")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(color)
                    }
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 6)
                .background(isCurrent ? color.opacity(0.06) : Color.clear, in: RoundedRectangle(cornerRadius: 4))
            }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Button(action: { showResetConfirm = true }) {
                Image(systemName: "arrow.counterclockwise").font(.system(size: 11))
            }
            .buttonStyle(.plain).foregroundStyle(theme.textTertiary)
            .alert("确认重置", isPresented: $showResetConfirm) {
                Button("取消", role: .cancel) {}
                Button("重置", role: .destructive) { onReset?() }
            } message: {
                Text("将清空今日所有计时数据，确定重置吗？")
            }

            Spacer()

            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { showLevelRules.toggle() } }) {
                HStack(spacing: 4) {
                    Circle().fill(theme.accent).frame(width: 5, height: 5)
                    Text(stateLabel)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(theme.textSecondary)
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(theme.textTertiary)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: { showQuitConfirm = true }) {
                Image(systemName: "xmark.circle").font(.system(size: 11))
            }
            .buttonStyle(.plain).foregroundStyle(theme.textTertiary)
            .alert("确认退出", isPresented: $showQuitConfirm) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) { NSApplication.shared.terminate(nil) }
            } message: {
                Text("退出后将停止计时，确定退出吗？")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Shared Components

    private var card: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(theme.cardBg)
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(theme.cardBorder, lineWidth: 0.5))
    }

    private func bar(value: Double, leftText: String, rightText: String) -> some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(theme.barTrack)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(theme.barFill)
                        .frame(width: geo.size.width * value)
                }
            }
            .frame(height: 4)

            HStack {
                Text(leftText)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Text(rightText)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private var toast: some View {
        VStack {
            Spacer()
            Text(levelUpText)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(.ultraThinMaterial)
                        .overlay(Capsule().strokeBorder(theme.accent.opacity(0.3), lineWidth: 1))
                )
            Spacer().frame(height: 32)
        }
        .transition(.scale(scale: 0.8).combined(with: .opacity))
        .allowsHitTesting(false)
    }

    // MARK: - State

    private var stateEmoji: String {
        switch sessionManager.state {
        case .working: return sessionManager.brickLevel.icon
        case .moyu: return sessionManager.fishLevel.icon
        case .overtime: return "🚨"
        case .paused: return "💤"
        case .idle: return "🐟"
        case .finished: return "✅"
        }
    }

    private var stateSubtitle: String {
        switch sessionManager.state {
        case .working: return "搬砖中 · \(sessionManager.brickLevel.name)"
        case .moyu: return "摸鱼中 · \(sessionManager.fishLevel.name)"
        case .overtime: return "免费加班中"
        case .paused: return "已离开"
        case .idle: return "待命"
        case .finished: return "今日收工"
        }
    }

    private var stateLabel: String {
        switch sessionManager.state {
        case .working: return "搬砖中"
        case .moyu: return "摸鱼中"
        case .overtime: return "免费加班"
        case .paused: return "已离开"
        case .idle: return "待命"
        case .finished: return "收工"
        }
    }

    // MARK: - Level Up

    private func checkLevelUp() {
        let b = sessionManager.brickLevel.rawValue
        let f = sessionManager.fishLevel.rawValue
        if b > lastBrickLevel { lastBrickLevel = b; triggerLevelUp("🧱 升级！\(sessionManager.brickLevel.name)") }
        if f > lastFishLevel { lastFishLevel = f; triggerLevelUp("\(sessionManager.fishLevel.icon) 进化为\(sessionManager.fishLevel.name)！") }
    }

    private func triggerLevelUp(_ t: String) {
        levelUpText = t
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showLevelUp = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            withAnimation(.easeOut) { showLevelUp = false }
        }
    }

    // MARK: - Copy Refresh

    private func startCopyTimer() {
        copyTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { _ in refreshCopy() }
    }

    private func refreshCopy() {
        let h = Calendar.current.component(.hour, from: Date())
        if isOvertime {
            copyText = copyWriter.getOvertimeCopy(overtimeEarned: sessionManager.capitalistProfit,
                                                   overtimeHours: Double(sessionManager.currentEarnings.overtimeSeconds) / 3600.0)
        } else if sessionManager.state == .moyu {
            copyText = copyWriter.getMoyuPraiseCopy(minutes: max(1, sessionManager.moyuSeconds / 60), earned: sessionManager.moyuEarnings)
        } else if h >= 18 {
            copyText = copyWriter.getTimeAwareCopy(earned: sessionManager.totalEarnings, hour: h, extra: 0)
        } else {
            copyText = copyWriter.getRandomCopy(earned: sessionManager.totalEarnings, perSecond: sessionManager.calculator.perSecondRate, hour: h)
        }
    }
}

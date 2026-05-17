import SwiftUI

struct OnboardingView: View {
    @State private var step = 1
    @State private var salaryType: SalaryType = .monthly
    @State private var amount: String = ""
    @State private var workDays: String = "22"
    @State private var standardHours: String = "8"

    var onComplete: ((SalaryType, Double, Int, Double) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // Step indicator
            HStack(spacing: 6) {
                ForEach(1...3, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.accentColor : Color.gray.opacity(0.2))
                        .frame(width: i == step ? 20 : 8, height: 4)
                        .animation(.easeInOut(duration: 0.2), value: step)
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Content
            Group {
                switch step {
                case 1: step1View
                case 2: step2View
                case 3: step3View
                default: EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 24)

            Spacer(minLength: 0)

            // Navigation
            navigationBar
                .padding(20)
        }
        .frame(width: 340, height: 440)
    }

    // MARK: - Step 1: Salary Type

    private var step1View: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("你怎么被剥削的？")
                    .font(.system(size: 18, weight: .bold))
                Text("选择你的薪资模式和金额")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Picker("", selection: $salaryType) {
                Text("月薪").tag(SalaryType.monthly)
                Text("日薪").tag(SalaryType.daily)
                Text("时薪").tag(SalaryType.hourly)
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                Text("¥")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.secondary)
                TextField("输入金额", text: $amount)
                    .font(.system(size: 22, weight: .medium, design: .monospaced))
                    .textFieldStyle(.plain)
            }
            .padding(12)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))

            if let amt = Double(amount), amt > 0 {
                let dailyWage = salaryType == .monthly ? amt / Double(Int(workDays) ?? 22) :
                    (salaryType == .daily ? amt : amt * (Double(standardHours) ?? 8))
                let perSecond = dailyWage / (Double(standardHours) ?? 8) / 3600.0

                VStack(spacing: 4) {
                    Text("每秒赚 \(String(format: "¥%.4f", perSecond))")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Color.accentColor)
                    Text("看起来不多，但积少成多 💪")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
                .padding(.top, 4)
            }
        }
    }

    // MARK: - Step 2: Work Hours

    private var step2View: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("你每天被关多久？")
                    .font(.system(size: 18, weight: .bold))
                Text("设置标准工作时间")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                if salaryType == .monthly {
                    HStack {
                        Text("每月工作天数")
                            .font(.system(size: 13))
                        Spacer()
                        TextField("", text: $workDays)
                            .font(.system(size: 15, weight: .medium, design: .monospaced))
                            .textFieldStyle(.plain)
                            .frame(width: 40)
                            .multilineTextAlignment(.trailing)
                        Text("天")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                }

                HStack {
                    Text("每天标准工时")
                        .font(.system(size: 13))
                    Spacer()
                    TextField("", text: $standardHours)
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                        .textFieldStyle(.plain)
                        .frame(width: 40)
                        .multilineTextAlignment(.trailing)
                    Text("小时")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
            }

            Text("超过标准工时的部分会计入「资本家盈利」")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Step 3: Confirmation

    private var step3View: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("确认你的搬砖配置")
                    .font(.system(size: 18, weight: .bold))
                Text("随时可以在设置中修改")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                configRow(label: "薪资模式", value: salaryType == .monthly ? "月薪" : (salaryType == .daily ? "日薪" : "时薪"))
                configRow(label: "金额", value: "¥\(amount)")
                if salaryType == .monthly {
                    configRow(label: "工作天数", value: "\(workDays) 天/月")
                }
                configRow(label: "标准工时", value: "\(standardHours) 小时/天")

                Divider().padding(.vertical, 4)

                let calculator = makeCalculator()
                configRow(label: "日薪", value: TimeFormatter.formatCurrency(calculator.dailyWage))
                configRow(label: "时薪", value: TimeFormatter.formatCurrency(calculator.hourlyWage))
                configRow(label: "秒薪", value: String(format: "¥%.4f", calculator.perSecondRate))
            }
            .padding(14)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 10))

            Text("\"搬砖配置完成。祝你今天少亏一点。\"")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .italic()
        }
    }

    private func configRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
    }

    // MARK: - Navigation

    private var navigationBar: some View {
        HStack {
            if step > 1 {
                Button("上一步") { step -= 1 }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .font(.system(size: 12))
            }

            Spacer()

            if step < 3 {
                Button(action: { step += 1 }) {
                    Text("下一步 →")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(step == 1 && amount.isEmpty)
                .opacity(step == 1 && amount.isEmpty ? 0.5 : 1.0)
            } else {
                Button(action: { finish() }) {
                    Text("开始搬砖 🧱")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Helpers

    private func makeCalculator() -> SalaryCalculator {
        SalaryCalculator(
            salaryType: salaryType,
            amount: Double(amount) ?? 0,
            workDaysPerMonth: Int(workDays) ?? 22,
            standardHours: Double(standardHours) ?? 8
        )
    }

    private func finish() {
        let amt = Double(amount) ?? 0
        let days = Int(workDays) ?? 22
        let hours = Double(standardHours) ?? 8
        onComplete?(salaryType, amt, days, hours)
    }
}

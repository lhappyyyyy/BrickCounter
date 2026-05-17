import Foundation

struct EarningsResult {
    let personalEarnings: Double
    let capitalistProfit: Double
    let isOvertime: Bool
    let workedSeconds: Int
    let overtimeSeconds: Int
}

struct SalaryCalculator {
    let salaryType: SalaryType
    let amount: Double
    let workDaysPerMonth: Int
    let standardHours: Double

    var dailyWage: Double {
        switch salaryType {
        case .monthly:
            return amount / Double(workDaysPerMonth)
        case .daily:
            return amount
        case .hourly:
            return amount * standardHours
        }
    }

    var hourlyWage: Double {
        return dailyWage / standardHours
    }

    var perSecondRate: Double {
        return dailyWage / standardHours / 3600.0
    }

    var standardSeconds: Int {
        return Int(standardHours * 3600)
    }

    func calculateEarnings(workedDuration: TimeInterval) -> EarningsResult {
        let standardDuration = TimeInterval(standardSeconds)
        let isOvertime = workedDuration > standardDuration
        let effectiveDuration = min(workedDuration, standardDuration)
        let overtimeDuration = max(0, workedDuration - standardDuration)

        let personalEarnings = effectiveDuration * perSecondRate
        let capitalistProfit = overtimeDuration * perSecondRate

        return EarningsResult(
            personalEarnings: personalEarnings,
            capitalistProfit: capitalistProfit,
            isOvertime: isOvertime,
            workedSeconds: Int(workedDuration),
            overtimeSeconds: Int(overtimeDuration)
        )
    }

    /// Convenience for tests using integer seconds
    func calculateEarnings(workedSeconds: Int) -> EarningsResult {
        calculateEarnings(workedDuration: TimeInterval(workedSeconds))
    }
}

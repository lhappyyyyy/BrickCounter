import Testing
@testable import BrickCounter

@Suite("SalaryCalculator Tests")
struct SalaryCalculatorTests {

    @Test("Monthly salary converts to correct per-second rate")
    func monthlySalaryConversion() {
        let calculator = SalaryCalculator(
            salaryType: .monthly,
            amount: 15000,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        let perSecond = calculator.perSecondRate
        #expect(abs(perSecond - 0.02367) < 0.001)
    }

    @Test("Daily salary converts to correct per-second rate")
    func dailySalaryConversion() {
        let calculator = SalaryCalculator(
            salaryType: .daily,
            amount: 500,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        let perSecond = calculator.perSecondRate
        #expect(abs(perSecond - 0.01736) < 0.001)
    }

    @Test("Hourly salary converts to correct per-second rate")
    func hourlySalaryConversion() {
        let calculator = SalaryCalculator(
            salaryType: .hourly,
            amount: 60,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        let perSecond = calculator.perSecondRate
        #expect(abs(perSecond - 0.01667) < 0.001)
    }

    @Test("Earnings within standard hours")
    func earningsWithinStandardHours() {
        let calculator = SalaryCalculator(
            salaryType: .daily,
            amount: 480,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        let result = calculator.calculateEarnings(workedSeconds: 14400)
        #expect(abs(result.personalEarnings - 240.0) < 0.01)
        #expect(result.capitalistProfit == 0)
        #expect(result.isOvertime == false)
    }

    @Test("Earnings exceed standard hours triggers overtime")
    func earningsOvertime() {
        let calculator = SalaryCalculator(
            salaryType: .daily,
            amount: 480,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        let result = calculator.calculateEarnings(workedSeconds: 32400)
        #expect(abs(result.personalEarnings - 480.0) < 0.01)
        #expect(abs(result.capitalistProfit - 60.0) < 0.01)
        #expect(result.isOvertime == true)
    }

    @Test("Daily wage calculation")
    func dailyWage() {
        let calculator = SalaryCalculator(
            salaryType: .monthly,
            amount: 15000,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        #expect(abs(calculator.dailyWage - 681.82) < 0.01)
    }

    @Test("Hourly wage calculation")
    func hourlyWage() {
        let calculator = SalaryCalculator(
            salaryType: .monthly,
            amount: 15000,
            workDaysPerMonth: 22,
            standardHours: 8
        )
        #expect(abs(calculator.hourlyWage - 85.23) < 0.01)
    }
}

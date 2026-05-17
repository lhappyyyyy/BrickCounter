import Foundation

// MARK: - Daily Record

struct DailyRecord: Codable, Identifiable {
    var id: String { dateString }
    let dateString: String          // "2026-05-16"
    let workEarnings: Double
    let moyuEarnings: Double
    let capitalistProfit: Double
    let workSeconds: Int
    let moyuSeconds: Int
    let totalElapsedSeconds: Int
    let brickLevel: Int
    let fishLevel: Int
    let dailyWage: Double

    var totalEarnings: Double { workEarnings + moyuEarnings }
    var workHours: Double { Double(workSeconds) / 3600.0 }
    var moyuHours: Double { Double(moyuSeconds) / 3600.0 }
}

// MARK: - Stats Period

enum StatsPeriod: String, CaseIterable {
    case week = "周"
    case month = "月"
}

// MARK: - Stats Summary

struct StatsSummary {
    let workEarnings: Double
    let moyuEarnings: Double
    let capitalistProfit: Double
    let recordCount: Int

    var totalEarnings: Double { workEarnings + moyuEarnings }

    static let empty = StatsSummary(
        workEarnings: 0,
        moyuEarnings: 0,
        capitalistProfit: 0,
        recordCount: 0
    )
}

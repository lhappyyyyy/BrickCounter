import Foundation

@Observable
class DailyRecordStore {
    private(set) var records: [DailyRecord] = []
    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("BrickCounter", isDirectory: true)
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        self.fileURL = appDir.appendingPathComponent("daily_records.json")
        loadRecords()
    }

    // MARK: - Archive

    func archive(_ record: DailyRecord) {
        if let idx = records.firstIndex(where: { $0.dateString == record.dateString }) {
            records[idx] = record
        } else {
            records.append(record)
        }
        saveRecords()
    }

    // MARK: - Query

    func records(for period: StatsPeriod) -> [DailyRecord] {
        let calendar = Calendar.current
        let now = Date()

        switch period {
        case .week:
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
            return records.filter { parseDate($0.dateString) >= weekStart }
        case .month:
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            return records.filter { parseDate($0.dateString) >= monthStart }
        }
    }

    func summary(for period: StatsPeriod) -> StatsSummary {
        let recs = records(for: period)
        guard !recs.isEmpty else { return .empty }

        return StatsSummary(
            workEarnings: recs.reduce(0.0) { $0 + $1.workEarnings },
            moyuEarnings: recs.reduce(0.0) { $0 + $1.moyuEarnings },
            capitalistProfit: recs.reduce(0.0) { $0 + $1.capitalistProfit },
            recordCount: recs.count
        )
    }

    func previousSummary(for period: StatsPeriod) -> StatsSummary {
        let calendar = Calendar.current
        let now = Date()
        let recs: [DailyRecord]

        switch period {
        case .week:
            let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))!
            let prevWeekStart = calendar.date(byAdding: .weekOfYear, value: -1, to: weekStart)!
            recs = records.filter {
                let d = parseDate($0.dateString)
                return d >= prevWeekStart && d < weekStart
            }
        case .month:
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now))!
            let prevMonthStart = calendar.date(byAdding: .month, value: -1, to: monthStart)!
            recs = records.filter {
                let d = parseDate($0.dateString)
                return d >= prevMonthStart && d < monthStart
            }
        }

        guard !recs.isEmpty else { return .empty }

        return StatsSummary(
            workEarnings: recs.reduce(0.0) { $0 + $1.workEarnings },
            moyuEarnings: recs.reduce(0.0) { $0 + $1.moyuEarnings },
            capitalistProfit: recs.reduce(0.0) { $0 + $1.capitalistProfit },
            recordCount: recs.count
        )
    }

    // MARK: - Date Helpers

    static func dateString(for date: Date) -> String {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        var adjusted = date
        if hour < 5 {
            adjusted = calendar.date(byAdding: .day, value: -1, to: date)!
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: adjusted)
    }

    private func parseDate(_ s: String) -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: s) ?? .distantPast
    }

    // MARK: - File I/O

    private func loadRecords() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([DailyRecord].self, from: data) else { return }
        records = decoded.sorted { $0.dateString < $1.dateString }
    }

    private func saveRecords() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}

import Foundation

enum AchievementCategory: String, Codable, CaseIterable {
    case milestone
    case streak
    case timeWarrior
    case nightOwl
    case growth
    case capitalist

    var icon: String {
        switch self {
        case .milestone: return "💰"
        case .streak: return "🔥"
        case .timeWarrior: return "⏰"
        case .nightOwl: return "🌙"
        case .growth: return "📈"
        case .capitalist: return "👔"
        }
    }
}

struct AchievementDefinition: Codable, Identifiable {
    let id: String
    let category: AchievementCategory
    let name: String
    let description: String
    let targetValue: Double
    let medal: String
}

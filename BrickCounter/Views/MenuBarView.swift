import Foundation

struct MenuBarFormatter {

    static func format(state: WorkState, manager: WorkSessionManager?) -> String {
        guard let m = manager else { return "🐟" }

        switch state {
        case .idle:
            return "🐟"
        case .working:
            return m.brickLevel.icon
        case .moyu:
            return m.fishLevel.icon
        case .overtime:
            return "🚨"
        case .paused:
            return "💤"
        case .finished:
            return "✅"
        }
    }
}

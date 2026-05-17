import Foundation

struct PurchaseTarget: Codable {
    let name: String
    let price: Double
    let icon: String
}

struct CopyTemplates: Codable {
    let onStart: [String]
    let purchasePower: [String]
    let richComparison: [String]
    let darkHumor: [String]
    let overtime: [String]
    let pauseResume: [String]
    let moyuPraise: [String]
    let moyuReminder: [String]
    let eveningEncouragement: [String]
    let nightEncouragement: [String]
    let basketUnlock: [String]
}

class CopyWriter {
    private let snarkLevel: Double
    private let nightEncouragementEnabled: Bool
    private let templates: CopyTemplates
    let targets: [PurchaseTarget]

    init(snarkLevel: Double = 0.8, nightEncouragement: Bool = true) {
        self.snarkLevel = snarkLevel
        self.nightEncouragementEnabled = nightEncouragement
        self.templates = Self.loadTemplates()
        self.targets = Self.loadTargets()
    }

    func getStartCopy() -> String {
        templates.onStart.randomElement() ?? "开工了。"
    }

    func getPurchasePowerCopy(earned: Double) -> String {
        let template = templates.purchasePower.randomElement() ?? "已薅 {count} 杯咖啡。"
        let matchingTarget = targets.first(where: { earned / $0.price >= 0.5 && earned / $0.price <= 10 })
            ?? targets.randomElement()!
        let count = earned / matchingTarget.price
        return template.replacingOccurrences(of: "{count}", with: String(format: "%.1f", count))
    }

    func getOvertimeCopy(overtimeEarned: Double, overtimeHours: Double) -> String {
        let template = templates.overtime.randomElement() ?? "你在免费加班！快跑！"
        return template
            .replacingOccurrences(of: "{overtime_earned}", with: String(format: "%.1f", overtimeEarned))
            .replacingOccurrences(of: "{overtime_hours}", with: String(format: "%.1f", overtimeHours))
    }

    func getMoyuPraiseCopy(minutes: Int, earned: Double) -> String {
        let template = templates.moyuPraise.randomElement() ?? "摸鱼赚了 ¥{earned}。"
        return template
            .replacingOccurrences(of: "{minutes}", with: "\(minutes)")
            .replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
    }

    func getMoyuReminderCopy(minutes: Int) -> String {
        let template = templates.moyuReminder.randomElement() ?? "该摸鱼了！"
        return template.replacingOccurrences(of: "{minutes}", with: "\(minutes)")
    }

    func getBasketUnlockCopy(item: String) -> String {
        let template = templates.basketUnlock.randomElement() ?? "+1 {item}!"
        return template.replacingOccurrences(of: "{item}", with: item)
    }

    func getTimeAwareCopy(earned: Double, hour: Int, extra: Double) -> String {
        if hour >= 21 && nightEncouragementEnabled {
            let template = templates.nightEncouragement.randomElement() ?? "快走！"
            return template.replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
        } else if hour >= 18 {
            let template = templates.eveningEncouragement.randomElement() ?? "今天够了。"
            return template
                .replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
                .replacingOccurrences(of: "{extra}", with: String(format: "%.1f", extra))
        }
        return getRandomCopy(earned: earned, perSecond: 0, hour: hour)
    }

    func getRandomCopy(earned: Double, perSecond: Double, hour: Int) -> String {
        let isEvening = hour >= 18

        if isEvening && nightEncouragementEnabled {
            let template = templates.eveningEncouragement.randomElement() ?? "下班吧。"
            return template
                .replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
                .replacingOccurrences(of: "{extra}", with: "0")
        }

        let pool = Int.random(in: 0...3)
        switch pool {
        case 0:
            return getPurchasePowerCopy(earned: earned)
        case 1:
            return getRichComparisonCopy(earned: earned, perSecond: perSecond)
        case 2:
            let template = templates.darkHumor.randomElement() ?? ""
            let perBreath = perSecond * 4 // ~4 seconds per breath
            return template
                .replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
                .replacingOccurrences(of: "{per_breath}", with: String(format: "%.3f", perBreath))
        default:
            return getMoyuReminderCopy(minutes: Int.random(in: 30...60))
        }
    }

    func getRichComparisonCopy(earned: Double, perSecond: Double) -> String {
        let template = templates.richComparison.randomElement() ?? "你赢了（精神上）。"
        let richPerSecond = 4000.0
        return template
            .replacingOccurrences(of: "{rich_earned}", with: String(format: "%.0f", richPerSecond))
            .replacingOccurrences(of: "{earned}", with: String(format: "%.1f", earned))
            .replacingOccurrences(of: "{ratio}", with: "\(Int(richPerSecond / max(perSecond, 0.001)))")
            .replacingOccurrences(of: "{per_second}", with: String(format: "%.4f", perSecond))
    }

    func getPauseResumeCopy() -> String {
        templates.pauseResume.randomElement() ?? "回来了。"
    }

    private static func loadTemplates() -> CopyTemplates {
        guard let url = Bundle.module.url(forResource: "CopyTemplates", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let templates = try? JSONDecoder().decode(CopyTemplates.self, from: data) else {
            return CopyTemplates(
                onStart: ["开始薅羊毛。"],
                purchasePower: ["薅了 {count} 杯咖啡。"],
                richComparison: ["你赢了。"],
                darkHumor: ["坐着赚钱中。"],
                overtime: ["免费加班中！快跑！"],
                pauseResume: ["摸鱼归来。"],
                moyuPraise: ["带薪摸鱼 ¥{earned}"],
                moyuReminder: ["该摸鱼了！"],
                eveningEncouragement: ["今天薅了 ¥{earned}，下班。"],
                nightEncouragement: ["快走！"],
                basketUnlock: ["+1 {item}!"]
            )
        }
        return templates
    }

    static func loadTargets() -> [PurchaseTarget] {
        guard let url = Bundle.module.url(forResource: "DefaultTargets", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let targets = try? JSONDecoder().decode([PurchaseTarget].self, from: data) else {
            return [PurchaseTarget(name: "咖啡", price: 15, icon: "☕")]
        }
        return targets
    }
}

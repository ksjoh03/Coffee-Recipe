//
//  AppTips.swift
//  Coffee Recipe
//
//  Small tips a new user sees once each, next to controls that are easy to miss.
//  TipKit remembers which ones have been seen.
//

import SwiftUI
import TipKit

enum AppTips {
    /// "Show tips again" in Settings raises this number. It's part of every tip's id,
    /// so each tip is new to TipKit and shows once more.
    static let generationKey = "tipsGeneration"

    static var generation: Int {
        UserDefaults.standard.integer(forKey: generationKey)
    }

    /// The generation whose tips were all closed by `dismissAll()`. Views check it
    /// before showing a tip: TipKit records an invalidation a moment later, so a bean
    /// opened right after an import could still show its first tip.
    static let skippedGenerationKey = "tipsSkippedGeneration"

    @MainActor
    static func configure() {
        #if DEBUG
        // Tips would cover the buttons the UI and speed tests tap. "-showTips" keeps them,
        // for checking a new user's first launch by hand.
        let isAutomated = Persistence.isRunningTests || Persistence.isUITesting || Persistence.isSpeedTest
        if isAutomated && !ProcessInfo.processInfo.arguments.contains("-showTips") {
            Tips.hideAllTipsForTesting()
        }
        #endif
        try? Tips.configure([.displayFrequency(.immediate)])
    }

    /// Closes every tip, for someone who already knows the app: their recipes came
    /// from a backup or from iCloud.
    static func dismissAll() {
        UserDefaults.standard.set(generation, forKey: skippedGenerationKey)
        BrewMethodTip().invalidate(reason: .actionPerformed)
        EquipmentTip().invalidate(reason: .actionPerformed)
        StartTimerTip().invalidate(reason: .actionPerformed)
        BeanCardTip().invalidate(reason: .actionPerformed)
    }

    /// The bean page's tips, one at a time, in the order a new user reaches their controls.
    static func beanPageTips() -> TipGroup {
        TipGroup(.ordered) {
            BrewMethodTip()
            EquipmentTip()
            StartTimerTip()
        }
    }
}

/// On the Espresso/Drip switch.
struct BrewMethodTip: Tip {
    var generation = AppTips.generation
    var id: String { "brewMethod.\(generation)" }

    var title: Text { Text("Espresso or drip") }
    var message: Text? { Text("Each keeps its own equipment and recipe.") }
    var image: Image? { Image(systemName: "cup.and.saucer") }
}

/// On the grinder and dripper (or machine) buttons.
struct EquipmentTip: Tip {
    var generation = AppTips.generation
    var id: String { "equipment.\(generation)" }

    var title: Text { Text("Switch equipment") }
    var message: Text? { Text("Tap to pick another grinder or dripper. Each pairing has its own recipe.") }
    var image: Image? { Image(systemName: "slider.horizontal.3") }
}

/// On a drip recipe's Start button.
struct StartTimerTip: Tip {
    var generation = AppTips.generation
    var id: String { "startTimer.\(generation)" }

    var title: Text { Text("Brew with the timer") }
    var message: Text? { Text("It tells you when to pour and how much.") }
    var image: Image? { Image(systemName: "timer") }
}

/// On the first bean card, for the touch-and-hold menu.
struct BeanCardTip: Tip {
    /// Sent when a bean's page closes, so the tip waits until the person has been
    /// into a bean and come back to Home.
    static let beanClosed = Tips.Event(id: "beanClosed")

    var generation = AppTips.generation
    var id: String { "beanCard.\(generation)" }

    var title: Text { Text("Touch and hold a bean") }
    var message: Text? { Text("Pin it to the top, or edit its name and color.") }
    var image: Image? { Image(systemName: "hand.tap") }

    var rules: [Rule] {
        #Rule(Self.beanClosed) { $0.donations.count >= 1 }
    }
}

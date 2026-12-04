//
//  BrewFeedback.swift
//  Coffee Recipe
//

import UIKit
import AudioToolbox

/// Sound and vibration for the drip timer.
/// System sounds follow the silent switch; vibration still works when the phone is silent.
@MainActor
enum BrewFeedback {

    /// System sound IDs. Change these to use different sounds.
    private static let startSound: SystemSoundID = 1104
    private static let endSound: SystemSoundID = 1007

    static func stepStarted() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        AudioServicesPlaySystemSound(startSound)
    }

    static func stepEnded() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        AudioServicesPlaySystemSound(endSound)
    }
}

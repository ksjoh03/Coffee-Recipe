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

    // Kept and warmed up ahead of time: a new generator starts the Taptic Engine
    // on the tap itself, so the buzz lands late and the tap feels slow.
    private static let impact = UIImpactFeedbackGenerator(style: .medium)
    private static let notification = UINotificationFeedbackGenerator()

    /// Call shortly before a step can start or end, so the feedback is instant.
    static func prepare() {
        impact.prepare()
        notification.prepare()
    }

    static func stepStarted() {
        impact.impactOccurred()
        AudioServicesPlaySystemSound(startSound)
        notification.prepare()
    }

    static func stepEnded() {
        notification.notificationOccurred(.success)
        AudioServicesPlaySystemSound(endSound)
    }
}

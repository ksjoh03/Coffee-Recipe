//
//  BrewPhase.swift
//  Coffee Recipe
//
//  Where a drip brew is: waiting for the tap that starts the bloom, or which step is
//  running, and what comes next.
//  Kept apart from the view so the steps can be tested without waiting for real time.
//

import Foundation

enum BrewPhase: Equatable {
    /// Not brewing: the recipe shows.
    case idle
    /// Waiting for a tap to start this step. Only the bloom waits: later pours start on their own.
    case prompt(Int)
    /// This step is running until `end`.
    case running(Int, end: Date)
    /// The last step is done: the finish screen shows.
    case finished

    /// A step's state in the list under the timer: 0 = not started, 1 = running, 2 = done.
    func state(of index: Int) -> Int {
        switch self {
        case .idle:
            return 0
        case .prompt(let current):
            return index < current ? 2 : 0
        case .running(let current, _):
            return index < current ? 2 : (index == current ? 1 : 0)
        case .finished:
            return 2
        }
    }

    /// Starts a step that lasts `seconds`.
    static func running(_ index: Int, seconds: Int, now: Date = Date()) -> BrewPhase {
        .running(index, end: now.addingTimeInterval(TimeInterval(max(seconds, 0))))
    }

    /// What follows when a step's time runs out at `end`: the next step starts at once,
    /// timed from that end so no seconds are lost. Steps whose time has already passed by
    /// `now` (the app was in the background) are skipped. After the last step: the finish screen.
    static func after(step index: Int, endedAt end: Date, seconds: [Int], now: Date = Date()) -> BrewPhase {
        var next = index + 1
        var nextEnd = end
        while seconds.indices.contains(next) {
            nextEnd = nextEnd.addingTimeInterval(TimeInterval(max(seconds[next], 0)))
            if nextEnd > now {
                return .running(next, end: nextEnd)
            }
            next += 1
        }
        return .finished
    }

    /// Whole seconds left until `end`, counting a part second as a full one. Never below 0.
    static func secondsLeft(until end: Date, now: Date = Date()) -> Int {
        max(Int(ceil(end.timeIntervalSince(now))), 0)
    }

    /// Grams in the cup before a step starts.
    static func grams(before index: Int, in steps: [PourStep]) -> Double {
        steps.prefix(max(index, 0)).reduce(0) { $0 + $1.grams }
    }

    /// How much the ring shows as poured. While pouring it runs one second ahead,
    /// so each one-second animation lands on the line exactly as time runs out.
    static func pouredAmount(before: Double, grams: Double, seconds: Int, remaining: Int?) -> Double {
        guard let remaining, seconds > 0 else { return before }
        let elapsed = min(max(Double(seconds - remaining + 1), 0), Double(seconds))
        return before + grams * elapsed / Double(seconds)
    }
}

//
//  BrewMode.swift
//  Coffee Recipe
//

import Foundation

/// The two extraction modes. Each mode keeps its own grinders, tools, and roasteries.
enum BrewMode: String, CaseIterable, Codable, Identifiable {
    case espresso
    case drip

    var id: String { rawValue }

    var title: String {
        switch self {
        case .espresso: return "Espresso"
        case .drip: return "Drip"
        }
    }

    /// What the app calls this mode's brewing equipment, the `Tool` model:
    /// an espresso machine, or a pour-over dripper.
    var toolNoun: String {
        switch self {
        case .espresso: return "machine"
        case .drip: return "dripper"
        }
    }

    var toolPlural: String {
        switch self {
        case .espresso: return "machines"
        case .drip: return "drippers"
        }
    }

    /// "espresso machine" or "dripper", for sentences.
    var toolFullName: String {
        switch self {
        case .espresso: return "espresso machine"
        case .drip: return "dripper"
        }
    }

    var toolIcon: String {
        switch self {
        case .espresso: return "cup.and.heat.waves"
        case .drip: return "drop"
        }
    }

    static let grinderIcon = "aqi.medium"
}

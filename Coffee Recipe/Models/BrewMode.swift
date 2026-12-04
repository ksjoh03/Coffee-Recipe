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
}

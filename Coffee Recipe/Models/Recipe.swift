//
//  Recipe.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Recipe: Identifiable, Codable, Equatable {
    
    let id = UUID()
    var grinder: String
    var tool: String
    let amount: String
    let grindLevelLow: String
    let grindLevelHigh: String
    let extraction: String?
    let bloom: String?
    let bloomTimeMin: String?
    let bloomTimeSec: String?
    let firstPour: String?
    let firstPourTimeMin: String?
    let firstPourTimeSec: String?
    let secondPour: String?
    let secondPourTimeMin: String?
    let secondPourTimeSec: String?
    let thirdPour: String?
    let thirdPourTimeMin: String?
    let thirdPourTimeSec: String?
    let fourthPour: String?
    let fourthPourTimeMin: String?
    let fourthPourTimeSec: String?
    let fifthPour: String?
    let fifthPourTimeMin: String?
    let fifthPourTimeSec: String?
    
    enum CodingKeys: String, CodingKey {
        case grinder
        case tool
        case amount
        case grindLevelLow
        case grindLevelHigh
        case extraction
        case bloom
        case bloomTimeMin
        case bloomTimeSec
        case firstPour
        case firstPourTimeMin
        case firstPourTimeSec
        case secondPour
        case secondPourTimeMin
        case secondPourTimeSec
        case thirdPour
        case thirdPourTimeMin
        case thirdPourTimeSec
        case fourthPour
        case fourthPourTimeMin
        case fourthPourTimeSec
        case fifthPour
        case fifthPourTimeMin
        case fifthPourTimeSec
    }
}

extension Recipe {
    init(grinder: String, tool: String, amount: String, grindLevelLow: String, grindLevelHigh: String) {
        self.grinder = grinder
        self.tool = tool
        self.amount = amount
        self.grindLevelLow = grindLevelLow
        self.grindLevelHigh = grindLevelHigh
        self.extraction = nil
        self.bloom = nil
        self.bloomTimeMin = nil
        self.bloomTimeSec = nil
        self.firstPour = nil
        self.firstPourTimeMin = nil
        self.firstPourTimeSec = nil
        self.secondPour = nil
        self.secondPourTimeMin = nil
        self.secondPourTimeSec = nil
        self.thirdPour = nil
        self.thirdPourTimeMin = nil
        self.thirdPourTimeSec = nil
        self.fourthPour = nil
        self.fourthPourTimeMin = nil
        self.fourthPourTimeSec = nil
        self.fifthPour = nil
        self.fifthPourTimeMin = nil
        self.fifthPourTimeSec = nil
    }
}

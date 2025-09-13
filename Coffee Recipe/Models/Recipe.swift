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
    var bloomTime: String?
    let firstPour: String?
    var firstPourTime: String?
    let secondPour: String?
    var secondPourTime: String?
    let thirdPour: String?
    var thirdPourTime: String?
    let fourthPour: String?
    var fourthPourTime: String?
    let fifthPour: String?
    var fifthPourTime: String?
    
    enum CodingKeys: String, CodingKey {
        case grinder
        case tool
        case amount
        case grindLevelLow
        case grindLevelHigh
        case extraction
        case bloom
        case bloomTime
        case firstPour
        case firstPourTime
        case secondPour
        case secondPourTime
        case thirdPour
        case thirdPourTime
        case fourthPour
        case fourthPourTime
        case fifthPour
        case fifthPourTime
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
        self.bloomTime = nil
        self.firstPour = nil
        self.firstPourTime = nil
        self.secondPour = nil
        self.secondPourTime = nil
        self.thirdPour = nil
        self.thirdPourTime = nil
        self.fourthPour = nil
        self.fourthPourTime = nil
        self.fifthPour = nil
        self.fifthPourTime = nil
    }
}

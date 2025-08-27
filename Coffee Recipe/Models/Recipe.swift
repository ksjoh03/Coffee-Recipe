//
//  Recipe.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Recipe: Codable, Equatable {
    let grinder: String
    let tool: String
    let amount: Double
    let grindLevelLow: Int
    let grindLevelHigh: Int
    let extraction: Int?
    let bloom: Int?
    let bloomTimeMin: Int?
    let bloomTimeSec: Int?
    let firstPour: Int?
    let firstPourTimeMin: Int?
    let firstPourTimeSec: Int?
    let secondPour: Int?
    let secondPourTimeMin: Int?
    let secondPourTimeSec: Int?
    let thirdPour: Int?
    let thirdPourTimeMin: Int?
    let thirdPourTimeSec: Int?
    let fourthPour: Int?
    let fourthPourTimeMin: Int?
    let fourthPourTimeSec: Int?
}

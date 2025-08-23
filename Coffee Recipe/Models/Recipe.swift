//
//  Recipe.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Recipe: Codable {
    let grinder: String
    let tool: String?
    let amount: Double?
    let grindLevelLow: Int?
    let grindLevelLHigh: Int?
    let extraction: Int?
    let bloom: Int?
    let bloomTimeMin: Int?
    let bloomTimeSec: Int?
    let firstPour: Int?
    let firstPourMin: Int?
    let firstPourSec: Int?
    let secondPour: Int?
    let secondPourMin: Int?
    let thirdPourSec: Int?
    let fourthPour: Int?
    let fourthPourMin: Int?
    let fourthPourSec: Int?
}

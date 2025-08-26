//
//  Espresso.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Coffee: Codable {
    
    var roasteries = [Roastery]()
    var currentRoastery: Roastery?
    var currentGrinder: String?
    var currentTool: String?
    var grinders = [String]()
    var tools = [String]()
}

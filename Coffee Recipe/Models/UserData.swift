//
//  UserData.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct UserData: Codable {
    var espresso: Coffee?
    var drip: Coffee?
    var currentExtractionMode: String?
    
}

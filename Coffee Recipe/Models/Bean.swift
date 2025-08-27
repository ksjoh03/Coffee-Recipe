//
//  Bean.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Bean: Codable, Identifiable, Equatable {
    
    let id = UUID()
    let name: String
    let color: String
    var recipes = [Recipe]()
    
    enum CodingKeys: String, CodingKey {
        case name
        case color
        case recipes
    }
}

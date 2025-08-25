//
//  Roastery.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Roastery: Codable, Identifiable {
    
    let id = UUID()
    let name: String
    var beans = [Bean]()
    
    enum CodingKeys: String, CodingKey {
            case name
            case beans
    }
}

//
//  Bean.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import Foundation

struct Bean: Codable, Identifiable {
    
    let id = UUID()
    let name: String
    let color: String
    let recipe: Recipe
    
}

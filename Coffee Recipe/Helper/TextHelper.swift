//
//  TextHelper.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import Foundation

struct TextHelper {
    static func convertStat(_ input: Double) -> String {
        return String(format: "%.1f", input)
    }
    
    static func limitChars(_ input: String, limit: Int) -> String {
        // If the input is above the limit, take the first "limit" number of characters
        if input.count > limit {
            return String(input.prefix(limit))
        }
        return input
    }
}

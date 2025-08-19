//
//  TextHelper.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/18/25.
//

import Foundation

struct TextHelper {
    static func convertStat(_ input: Double) -> String {
        switch input {
        case let stat where input > 1000:
            // Divide by 1000, replace with "k"
            let dividedStat = stat / 1000
            return "\(round(dividedStat * 10)/10)k"
        default:
            return String(Int(input))
        }
    }
    
    static func limitChars(_ input: String, limit: Int) -> String {
        // If the input is above the limit, take the first "limit" number of characters
        if input.count > limit {
            return String(input.prefix(limit))
        }
        return input
    }
}

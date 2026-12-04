//
//  TextHelper.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import Foundation

struct TextHelper {

    static func limitChars(_ input: String, limit: Int) -> String {
        // If the input is above the limit, take the first "limit" number of characters
        if input.count > limit {
            return String(input.prefix(limit))
        }
        return input
    }

    static func isBlank(_ input: String) -> Bool {
        input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

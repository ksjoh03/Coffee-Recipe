//
//  IdentifiableString.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import Foundation

struct IdentifiableString: Identifiable {
    let id = UUID().uuidString
    var value = ""
}

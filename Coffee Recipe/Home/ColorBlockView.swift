//
//  ColorBlockView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/27/25.
//

import SwiftUI

struct ColorBlockView: View {
    
    var color: String
    @Binding var colorName: String
    
    var body: some View {
        ZStack {
            Rectangle()
                .frame(width: 70, height: 70)
                .foregroundStyle(Color(color))
            
            if colorName == color {
                Image(systemName: "checkmark")
            }
        }
        .onTapGesture {
            colorName = color
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(color)
        .accessibilityAddTraits(colorName == color ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("color-\(color)")
    }
}


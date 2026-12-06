//
//  ColorBlockView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/27/25.
//

import SwiftUI

/// The bean colors in one row. Each gets an equal share of the width, up to a cap,
/// so on a wide screen (an open iPhone Duo) they stay together instead of spreading out.
struct BeanColorRow: View {
    @Binding var colorName: String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(BeanColors.all, id: \.self) { color in
                ColorBlockView(color: color, colorName: $colorName)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: 384, alignment: .leading)
    }
}

/// One color circle. The chosen one has a ring around it.
struct ColorBlockView: View {

    var color: String
    @Binding var colorName: String

    private var isSelected: Bool { colorName == color }

    var body: some View {
        Circle()
            .fill(Color(color))
            .frame(width: 32, height: 32)
            .overlay {
                Circle()
                    .stroke(Color(color), lineWidth: 2.5)
                    .padding(-5.5)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(isSelected ? 1 : 0.8)
            }
            .animation(.snappy(duration: 0.2), value: isSelected)
            // The whole slot is tappable, not just the 32-point circle.
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
            .onTapGesture {
                colorName = color
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(color)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("color-\(color)")
    }
}

#Preview {
    @Previewable @State var colorName = "Grass"
    BeanColorRow(colorName: $colorName)
        .padding(24)
}

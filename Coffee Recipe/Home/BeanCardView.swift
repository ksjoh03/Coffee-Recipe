//
//  BeanCardView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import SwiftUI

/// A bean on Home: a plain card with the bean's color as a solid edge.
struct BeanCardView: View {

    var size: CGFloat
    var color: Color
    var name: String
    var roastery: String? = nil
    var roastAge: String? = nil
    var isPinned = false

    static let cornerRadius: CGFloat = 16

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                if isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Pinned")
                }

                Spacer(minLength: 0)

                Text(name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(3)

                if let roastery {
                    Text(roastery)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if let roastAge {
                    Text(roastAge)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(14)

            Rectangle()
                .fill(color)
                .frame(width: max(size * 0.09, 12))
                .accessibilityHidden(true)
        }
        .frame(width: size, height: size)
        .background(Color(.secondarySystemGroupedBackground), in: shape)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
        .contentShape(.contextMenuPreview, shape)
        .contentShape(shape)
    }
}

#Preview {
    BeanCardView(size: 170, color: Color("Dark Red"), name: "Hair Bender", roastery: "Stumptown", roastAge: "12 days since roast", isPinned: true)
        .padding()
        .background(Color(.systemGroupedBackground))
}

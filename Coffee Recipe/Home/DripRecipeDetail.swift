//
//  DripRecipeDetail.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

/// One drip step: its water, the running total, and its time. Green while running, gray when done.
struct DripRecipeDetail: View {

    let title: String
    let grams: Double
    let total: Double
    let seconds: Int
    /// 0 = not started, 1 = running, 2 = done.
    let state: Int

    private var color: Color {
        switch state {
        case 1: return .green
        case 2: return .secondary
        default: return .primary
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(color)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text("+\(NumberText.format(grams))g")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Text("\(NumberText.format(total))g")
                .font(.headline)
                .foregroundStyle(color)
                .monospacedDigit()
                .frame(minWidth: 56, alignment: .trailing)

            Text("\(seconds)s")
                .font(.headline)
                .foregroundStyle(color)
                .monospacedDigit()
                .frame(minWidth: 44, alignment: .trailing)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    DripRecipeDetail(title: "Bloom", grams: 45, total: 45, seconds: 30, state: 0)
}

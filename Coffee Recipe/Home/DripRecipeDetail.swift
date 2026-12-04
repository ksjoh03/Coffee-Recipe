//
//  DripRecipeDetail.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

/// One drip step: its water, the running total, and its time.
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
        case 2: return .gray
        default: return .primary
        }
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.bigHeading)
                    .foregroundStyle(color)
                    .padding(.bottom, 10)

                HStack(alignment: .bottom, spacing: 0) {
                    Text("+")
                        .font(.system(size: 10))
                        .foregroundStyle(color)
                        .padding(.bottom, 7)

                    Text("\(NumberText.format(grams))g")
                        .font(.bigHeading)
                        .foregroundStyle(color)
                        .padding(.trailing, 10)
                        .padding(.bottom, 4)

                    Text("=")
                        .font(.system(size: 10))
                        .foregroundStyle(color)
                        .padding(.bottom, 7)
                        .padding(.trailing, 2)

                    Text("\(NumberText.format(total))g")
                        .font(.infoText)
                        .foregroundStyle(color)
                }
            }
            .frame(width: 200, alignment: .leading)
            .padding(.trailing, 30)

            VStack(alignment: .leading, spacing: 0) {
                Text("Time")
                    .font(.bigHeading)
                    .foregroundStyle(color)
                    .padding(.bottom, 10)

                Text("\(seconds)s")
                    .font(.infoText)
                    .foregroundStyle(color)
            }
        }
        .padding(.bottom, 35)
    }
}

#Preview {
    DripRecipeDetail(title: "Bloom", grams: 45, total: 45, seconds: 30, state: 0)
}

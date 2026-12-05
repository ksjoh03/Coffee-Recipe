//
//  BeanCardView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/20/25.
//

import SwiftUI

struct BeanCardView: View {

    @Environment(\.colorScheme) private var colorScheme

    var size: CGFloat
    var color: Color
    var name: String
    var roastery: String? = nil
    var roastAge: String? = nil
    var isPinned = false

    /// Secondary text on the card. The dark card is mid-gray, so the hint gray would nearly vanish on it.
    private var secondaryColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.9) : Color.hintGray
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15)
                .foregroundStyle(colorScheme == .dark ? Color("Gray Card") : .white)
                .shadow(color: colorScheme == .dark ? Color(red: 126/255, green: 126/255, blue: 126/255, opacity: 0.25) : Color(red: 0, green: 0, blue: 0, opacity: 0.25), radius: 4, x: 4, y: 4)

            Rectangle()
                .frame(width: size/3.5, height: size)
                .foregroundStyle(color)
                .clipShape(.rect(bottomTrailingRadius: 15, topTrailingRadius: 15))
                .shadow(color: colorScheme == .dark ? Color(red: 126/255, green: 126/255, blue: 126/255, opacity: 0.25) : Color(red: 0, green: 0, blue: 0, opacity: 0.25), radius: 10, x: -4, y: 0)
                .padding(.leading, size-size/3.5)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Spacer()

                    Text(name)
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if let roastery {
                        Text(roastery)
                            .font(.featuredText)
                            .foregroundStyle(secondaryColor)
                            .lineLimit(2)
                    }

                    if let roastAge {
                        Text(roastAge)
                            .font(.regularText)
                            .foregroundStyle(secondaryColor)
                    }
                }
                .frame(width: size/1.7)

                Spacer()
            }
            .padding(.leading, 15)
            .padding(.bottom, 15)

            if isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(secondaryColor)
                    .rotationEffect(.degrees(45))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, 15)
                    .padding(.top, 15)
                    .accessibilityLabel("Pinned")
            }
        }
        .frame(width: size, height: size)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 15))
        .padding(.trailing, 30)
    }
}

#Preview {
    BeanCardView(size: 156, color: Color("Dark Red"), name: "Hair Bender", roastery: "Stumptown", roastAge: "12 days since roast", isPinned: true)
}

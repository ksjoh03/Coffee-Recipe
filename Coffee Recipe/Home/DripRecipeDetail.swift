//
//  DripRecipeDetail.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct DripRecipeDetail: View {
    
    @Environment(\.colorScheme) private var colorScheme
    @Environment(CoffeeModel.self) private var model
    
    var name: String
    var tag: Int
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(titleString(for: name))
                    .font(.bigHeading)
                    .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                    .padding(.bottom, 10)
                
                HStack(alignment: .bottom, spacing: 0) {
                    Text("+")
                        .font(.system(size: 10))
                        .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                        .padding(.bottom, 7)
                    Text(amountString(for: name))
                        .font(.bigHeading)
                        .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                        .padding(.trailing, 10)
                        .padding(.bottom, 4)
                    
                    Text("=")
                        .font(.system(size: 10))
                        .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                        .padding(.bottom, 7)
                        .padding(.trailing, 2)
                    Text(combinedAmountString(for: name))
                        .font(.infoText)
                        .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                }
            }
            .frame(width: 200, alignment: .leading)
            .padding(.trailing, 30)
            
            
            VStack(alignment: .leading, spacing: 0) {
                Text("Time")
                    .font(.bigHeading)
                    .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
                    .padding(.bottom, 10)
                
                Text(timeString(for: name))
                    .font(.infoText)
                    .foregroundStyle(tag == 0 ? (colorScheme == .dark ? .white : .black) : tag == 1 ? .green : .gray)
            }
        }
        .padding(.bottom, 35)
    }
    
    private func titleString(for name: String) -> String {
        let title: String = {
            switch name {
            case "b": return "Bloom"
            case "f": return "1st Pour"
            case "s": return "2nd Pour"
            case "t": return "3rd Pour"
            case "o": return "4th Pour"
            default:  return "5th Pour"
            }
        }()
        return title
    }
    
    private func amountString(for name: String) -> String {
        let amount: String = {
            switch name {
                case "b": return model.displayRecipe?.bloom ?? "N/A"
                case "f": return model.displayRecipe?.firstPour ?? "N/A"
                case "s": return model.displayRecipe?.secondPour ?? "N/A"
                case "t": return model.displayRecipe?.thirdPour ?? "N/A"
                case "o": return model.displayRecipe?.fourthPour ?? "N/A"
                default:  return model.displayRecipe?.fifthPour ?? "N/A"
            }
        }()
        return "\(amount)g"
    }
    
    private func combinedAmountString(for name: String) -> String {
        // Helper to safely convert string to int
        func intValue(_ str: String?) -> Int {
            return Int(str ?? "0") ?? 0
        }

        let recipe = model.displayRecipe
        let bloom = intValue(recipe?.bloom)
        let first = intValue(recipe?.firstPour)
        let second = intValue(recipe?.secondPour)
        let third = intValue(recipe?.thirdPour)
        let fourth = intValue(recipe?.fourthPour)
        let fifth = intValue(recipe?.fifthPour)

        let total: Int
        switch name {
        case "b":
            total = bloom
        case "f":
            total = bloom + first
        case "s":
            total = bloom + first + second
        case "t":
            total = bloom + first + second + third
        case "o":
            total = bloom + first + second + third + fourth
        default:
            total = bloom + first + second + third + fourth + fifth
        }

        return "\(total)g"
    }
    
    private func timeString(for name: String) -> String {
        let minutes: String
        let seconds: Int
        switch name {
            case "b":
                minutes = model.displayRecipe?.bloomTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.bloomTimeSec ?? "0") ?? 0
            case "f":
                minutes = model.displayRecipe?.firstPourTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.firstPourTimeSec ?? "0") ?? 0
            case "s":
                minutes = model.displayRecipe?.secondPourTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.secondPourTimeSec ?? "0") ?? 0
            case "t":
                minutes = model.displayRecipe?.thirdPourTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.thirdPourTimeSec ?? "0") ?? 0
            case "o":
                minutes = model.displayRecipe?.fourthPourTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.fourthPourTimeSec ?? "0") ?? 0
            default:
                minutes = model.displayRecipe?.fifthPourTimeMin ?? "0"
                seconds = Int(model.displayRecipe?.fifthPourTimeSec ?? "0") ?? 0
        }
        return "\(minutes):\(seconds < 10 ? "0" : "")\(seconds)"
    }
}

#Preview {
    DripRecipeDetail(name: "bloom", tag: 0)
}

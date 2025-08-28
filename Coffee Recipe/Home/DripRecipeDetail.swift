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
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text(name == "b" ? "Bloom" : name == "f" ? "1st Pour" : name == "s" ? "2nd Pour" : name == "t" ? "3rd Pour" : "4th Pour")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 10)
                
                Text("\(name == "b" ? model.displayRecipe!.bloom! : name == "f" ? model.displayRecipe!.firstPour! : name == "s" ? model.displayRecipe!.secondPour! : name == "t" ? model.displayRecipe!.thirdPour! : model.displayRecipe!.fourthPour!)g")
                    .font(.infoText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
            }
            .frame(width: 150, alignment: .leading)
            .padding(.trailing, 30)
            
            
            VStack(alignment: .leading, spacing: 0) {
                Text("Time")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .padding(.bottom, 10)
                
                Text("\(name == "b" ? model.displayRecipe!.bloomTimeMin! : name == "f" ? model.displayRecipe!.firstPourTimeMin! : name == "s" ? model.displayRecipe!.secondPourTimeMin! : name == "t" ? model.displayRecipe!.thirdPourTimeMin! : model.displayRecipe!.fourthPourTimeMin!):\(Int(name == "b" ? model.displayRecipe!.bloomTimeSec! : name == "f" ? model.displayRecipe!.firstPourTimeSec! : name == "s" ? model.displayRecipe!.secondPourTimeSec! : name == "t" ? model.displayRecipe!.thirdPourTimeSec! : model.displayRecipe!.fourthPourTimeSec!)! < 10 ? "0" : "")\(name == "b" ? model.displayRecipe!.bloomTimeSec! : name == "f" ? model.displayRecipe!.firstPourTimeSec! : name == "s" ? model.displayRecipe!.secondPourTimeSec! : name == "t" ? model.displayRecipe!.thirdPourTimeSec! : model.displayRecipe!.fourthPourTimeSec!)")
                    .font(.infoText)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
            }
        }
        .padding(.bottom, 35)
    }
}

#Preview {
    DripRecipeDetail(name: "bloom")
}

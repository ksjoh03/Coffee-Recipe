//
//  RoeasteryView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/23/25.
//

import SwiftUI
import FirebaseFirestore

struct RoasteryView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
        
    var body: some View {
        VStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    ZStack {
                        Circle()
                            .frame(width: 44)
                            .foregroundStyle(Color("Gray Sheet Button"))
                        
                        Image("Xmark")
                    }
                }
                
                Spacer()
                
                Text("Roastery Selection")
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                    .font(.system(size: 17, weight: .semibold))
                    .padding(.trailing, 44)
                
                Spacer()
            }
            .padding(16)
            .padding(.bottom, 20)
            
            VStack(alignment: .leading, spacing: 0) {
                Divider()
                
                HStack {
                    Button("+ Add new roastery") {
                        // TODO
                    }
                    .font(.smallHeading)
                    
                    Spacer()
                }
                .padding(.vertical, 17)
                
                Divider()
                
                List {
                    ForEach(model.data.roasteries) { roastery in
                        HStack {
                            Text(roastery.name)
                                .foregroundStyle(colorScheme == .dark ? .white : .black)
                                .font(.bigHeading)
                                .padding(.vertical, 15)
                            
                            Spacer()
                            
                            if roastery.name == model.data.currentRoastery!.name {
                                Image(systemName: "checkmark")
                                    .padding(.trailing, 10)
                            }
                        }
                        .onTapGesture {
                            model.updateCurrentRoastery(roastery)
                            dismiss()
                        }
                    }
                    .listRowInsets(EdgeInsets())
                }
                .listStyle(.plain)
            }
            .padding(.horizontal, 30)
        }
    }
}

#Preview {
    RoasteryView()
}

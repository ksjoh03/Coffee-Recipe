//
//  RoeasteryView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/23/25.
//

import SwiftUI
import FirebaseFirestore

struct RoasteryView: View {
    
    @Environment(CoffeeModel.self) var model
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss
    
    let db = Firestore.firestore()
    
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
            
            VStack(spacing: 0) {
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
                        Text(roastery.name)
                            .foregroundStyle(colorScheme == .dark ? .white : .black)
                            .font(.bigHeading)
                            .padding(.vertical, 15)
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

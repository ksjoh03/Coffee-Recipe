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
        
    @State private var newRoastery: Roastery?
    @State private var showPopUp = false
    
    var body: some View {
        ZStack {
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
                            newRoastery = Roastery(name: "")
                        }
                        .font(.smallHeading)
                        
                        Spacer()
                    }
                    .padding(.vertical, 17)
                    
                    Divider()
                    
                    List {
                        let sortedArray = model.data.roasteries.sorted(by: {u1, u2 in
                            u1.name < u2.name
                        })
                        
                        ForEach(sortedArray) { roastery in
                            HStack {
                                Text(roastery.name)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .font(.bigHeading)
                                    .padding(.vertical, 15)
                                    .swipeActions(allowsFullSwipe: false) {
                                        Button("Delete") {
                                            if roastery.name != model.data.currentRoastery!.name {
                                                model.deleteRoastery(roastery)
                                            }
                                            else {
                                                showPopUp = true
                                            }
                                        }
                                        .tint(.red)
                                    }
                                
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
                            .onLongPressGesture {
                                newRoastery = roastery
                            }
                        }
                        .listRowInsets(EdgeInsets())
                    }
                    .listStyle(.plain)
                }
                .padding(.horizontal, 30)
            }
            
            if self.showPopUp {
                VStack {
                    Spacer()
                    
                    ZStack {
                        RoundedRectangle(cornerRadius: 15)
                            .foregroundStyle(colorScheme == .dark ? Color("Gray Card") : .white)
                        
                        VStack(alignment: .center, spacing: 0) {
                            Spacer()
                            
                            Text("You cannot delete the current roastery.\nPlease select another roastery as your current roastery and try again.")
                                .multilineTextAlignment(.center)
                                .padding(10)
                            
                            Spacer()
                            
                            Divider()
                                .padding(.horizontal, 5)
                            
                            Button("OK") {
                                showPopUp.toggle()
                            }
                            .buttonStyle(.borderless)
                            .padding(.vertical, 15)
                        }
                    }
                    .frame(height: 170)
                    .padding(.horizontal, 30)
                    
                    Spacer()
                }
                .background(
                    Color.black.opacity(0.65)
                        .edgesIgnoringSafeArea(.all)
                        .onTapGesture {
                            self.showPopUp.toggle()
                        }
                )
                    
            }
        }
        .sheet(item: $newRoastery) { roastery in
            let isEdit = roastery.name.trimmingCharacters(in: .whitespacesAndNewlines) != ""
            
            EditRoasteryView(roastery: roastery, isEditMode: isEdit)
                .presentationDetents([.fraction(0.2)])
        }
    }
}

#Preview {
    RoasteryView()
}

//
//  GrinderView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct GrinderView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    @State private var newGrinder: IdentifiableString?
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
                    
                    Text("Grinder Selection")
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
                        Button("+ Add new grinder") {
                            self.newGrinder = IdentifiableString()
                        }
                        .font(.smallHeading)
                        
                        Spacer()
                    }
                    .padding(.vertical, 17)
                    
                    Divider()
                    
                    List {
                        let sortedArray = model.data.grinders.sorted(by: {u1, u2 in
                            u1 < u2
                        })
                        
                        ForEach(sortedArray, id: \.self) { grinder in
                            HStack {
                                Text(grinder)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .font(.bigHeading)
                                    .padding(.vertical, 15)
                                    .swipeActions(allowsFullSwipe: false) {
                                        Button("Delete") {
                                            if grinder != model.data.currentGrinder {
                                                model.deleteGrinder(grinder)
                                            }
                                            else {
                                                showPopUp = true
                                            }
                                        }
                                        .tint(.red)
                                    }
                                
                                Spacer()
                                
                                if grinder == model.data.currentGrinder {
                                    Image(systemName: "checkmark")
                                        .padding(.trailing, 10)
                                }
                            }
                            .onTapGesture {
                                model.updateCurrentGrinder(grinder)
                                dismiss()
                            }
                            .onLongPressGesture {
                                newGrinder = IdentifiableString(value: grinder)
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
                            
                            Text("You cannot delete the current grinder.\nPlease select another grinder as your current grinder and try again.")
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
        .sheet(item: $newGrinder) { grinder in
            
            let isEdit = grinder.value.trimmingCharacters(in: .whitespacesAndNewlines) != ""
            
            EditGrinderView(grinder: grinder.value, isEditMode: isEdit)
                .presentationDetents([.fraction(0.2)])
        }
    }
}

#Preview {
    GrinderView()
}

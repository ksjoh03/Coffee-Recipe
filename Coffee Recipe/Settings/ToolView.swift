//
//  ToolView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct ToolView: View {
    
    @Environment(CoffeeModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    @State private var newTool: IdentifiableString?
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
                    
                    Text("Tool Selection")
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
                        Button("+ Add new tool") {
                            self.newTool = IdentifiableString()
                        }
                        .font(.smallHeading)
                        
                        Spacer()
                    }
                    .padding(.vertical, 17)
                    
                    Divider()
                    
                    List {
                        let sortedArray = model.data.tools.sorted(by: {u1, u2 in
                            u1 < u2
                        })
                        
                        ForEach(sortedArray, id: \.self) { tool in
                            HStack {
                                Text(tool)
                                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                                    .font(.bigHeading)
                                    .padding(.vertical, 15)
                                    .swipeActions(allowsFullSwipe: false) {
                                        Button("Delete") {
                                            if tool != model.data.currentTool {
                                                model.deleteTool(tool)
                                            }
                                            else {
                                                showPopUp = true
                                            }
                                        }
                                        .tint(.red)
                                    }
                                
                                Spacer()
                                
                                if tool == model.data.currentTool {
                                    Image(systemName: "checkmark")
                                        .padding(.trailing, 10)
                                }
                            }
                            .onTapGesture {
                                model.updateCurrentTool(tool)
                                dismiss()
                            }
                            .onLongPressGesture {
                                newTool = IdentifiableString(value: tool)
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
                            
                            Text("You cannot delete the current tool.\nPlease select another tool as your current tool and try again.")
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
        .sheet(item: $newTool) { tool in
            
            let isEdit = tool.value.trimmingCharacters(in: .whitespacesAndNewlines) != ""
            
            EditToolView(tool: tool.value, isEditMode: isEdit)
                .presentationDetents([.fraction(0.2)])
        }
    }
}

#Preview {
    ToolView()
}

//
//  EditToolView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/26/25.
//

import SwiftUI

struct EditToolView: View {
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var tool: String
    var isEditMode: Bool
    
    @State private var toolName: String = ""
    @State private var showWarning = false
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(isEditMode ? "Edit tool" : "Add Tool")
                .font(.bigHeading)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
            HStack {
                TextField("Tool name", text: $toolName)
                    .font(.mainText)
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("Gray Text Box"))
                    )
                    .onChange(of: toolName) { oldValue, newValue in
                        toolName = TextHelper.limitChars(toolName, limit: 60)
                    }
                
                Button(isEditMode ? "Save" : "Add") {
                    if tool == toolName {
                        dismiss()
                    }
                    else if model.duplicateTool(toolName) {
                        showWarning = true
                    }
                    else {
                        if isEditMode {
                            model.editTool(oldTool: tool, newTool: toolName)
                        }
                        else {
                            model.addTool(toolName)
                        }
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 20))
                .disabled(toolName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            
            if self.showWarning {
                Text("You already have a tool with this name. Please choose a different name.")
                    .font(.featuredText)
                    .foregroundStyle(.red)
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.top)
        .onAppear {
            toolName = tool
        }
    }
}

#Preview {
    EditToolView(tool: "", isEditMode: false)
}

//
//  EditBeanView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/27/25.
//

import SwiftUI

struct EditBeanView: View {
    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    var bean: Bean
    var isEditMode: Bool
    
    @State private var beanName: String = ""
    @State private var colorName: String = ""
    @State private var showWarning = false
    @State private var showConfirmation = false
    
    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 10) {
                Text(isEditMode ? "Edit Bean" : "Add Bean")
                    .font(.bigHeading)
                    .foregroundStyle(colorScheme == .dark ? .white : .black)
                
                TextField("Bean name", text: $beanName)
                    .font(.mainText)
                    .padding(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color("Gray Text Box"))
                    )
                    .padding(.bottom, 10)
                    .onChange(of: beanName) { oldValue, newValue in
                        beanName = TextHelper.limitChars(beanName, limit: 34)
                    }
                
                if self.showWarning {
                    Text("You already have a bean with this name. Please choose a different name.")
                        .font(.featuredText)
                        .foregroundStyle(.red)
                }
                
                HStack {
                    ColorBlockView(color: "Dark Red", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Tangerine", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Lemon", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Grass", colorName: $colorName)
                }
                
                HStack {
                    ColorBlockView(color: "Dark Mint", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Deep Blue", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Grape", colorName: $colorName)
                    Spacer()
                    
                    ColorBlockView(color: "Hot Pink", colorName: $colorName)
                }
                .padding(.bottom, 10)
                
                HStack {
                    Button(isEditMode ? "Save" : "Add") {
                        if bean.name == beanName && bean.color == colorName {
                            dismiss()
                        }
                        else if bean.name == beanName && bean.color != colorName {
                            var newBean = Bean(name: beanName, color: colorName)
                            newBean.recipes = bean.recipes
                            
                            model.editBean(oldBean: bean, newBean: newBean)
                            dismiss()
                        }
                        else if model.duplicateBean(beanName) {
                            showWarning = true
                        }
                        else {
                            if isEditMode {
                                var newBean = Bean(name: beanName, color: colorName)
                                newBean.recipes = bean.recipes
                                
                                model.editBean(oldBean: bean, newBean: newBean)
                            }
                            else {
                                model.addBean(beanName, colorName)
                            }
                            dismiss()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 20))
                    .disabled(beanName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || colorName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    
                    Spacer()
                    
                    if isEditMode {
                        // Show Delete button
                        Button("Delete") {
                            // Show confirmation dialogue
                            showConfirmation = true
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.roundedRectangle(radius: 20))
                        .tint(.red)
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top)
            
        }
        .confirmationDialog("Really delete?", isPresented: $showConfirmation, titleVisibility: .visible) {
            Button("Yes, delete it") {
                model.deleteBean(bean)
                dismiss()
            }
        }
        .onAppear {
            beanName = bean.name
            colorName = bean.color
        }
    }
}

#Preview {
    EditBeanView(bean: Bean(name: "", color: ""), isEditMode: false)
}

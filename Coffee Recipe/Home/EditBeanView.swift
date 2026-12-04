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

    let roastery: Roastery
    /// Nil when adding a new bean.
    let bean: Bean?

    @State private var beanName = ""
    @State private var colorName = ""
    @State private var hasRoastDate = false
    @State private var roastDate = Date()
    @State private var showWarning = false
    @State private var showConfirmation = false

    private var isEditMode: Bool { bean != nil }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                Text(isEditMode ? "Edit Bean" : "Add Bean")
                    .font(.bigHeading)
                    .foregroundStyle(.primary)

                TextField("Bean name", text: $beanName)
                    .textBox()
                    .padding(.bottom, 10)
                    .onChange(of: beanName) { _, newValue in
                        beanName = TextHelper.limitChars(newValue, limit: 34)
                        showWarning = false
                    }

                if showWarning {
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

                Toggle(isOn: $hasRoastDate.animation()) {
                    Text("Roast date")
                        .font(.smallHeading)
                        .foregroundStyle(.primary)
                }

                if hasRoastDate {
                    DatePicker("Roasted on", selection: $roastDate, in: ...Date(), displayedComponents: .date)
                        .font(.mainText)
                }

                HStack {
                    Button(isEditMode ? "Save" : "Add") {
                        save()
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 20))
                    .disabled(TextHelper.isBlank(beanName) || colorName.isEmpty)

                    Spacer()

                    if isEditMode {
                        Button("Delete") {
                            showConfirmation = true
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.roundedRectangle(radius: 20))
                        .tint(.red)
                    }
                }
                .padding(.top, 10)
            }
            .padding(.horizontal)
            .padding(.top)
        }
        .confirmationDialog("Really delete?", isPresented: $showConfirmation, titleVisibility: .visible) {
            Button("Yes, delete it", role: .destructive) {
                if let bean, model.delete(bean) {
                    dismiss()
                }
            }
        } message: {
            Text("This also deletes the bean's recipes.")
        }
        .onAppear {
            beanName = bean?.name ?? ""
            colorName = bean?.colorName ?? ""
            hasRoastDate = bean?.roastDate != nil
            roastDate = bean?.roastDate ?? Date()
        }
    }

    private func save() {
        let newRoastDate = hasRoastDate ? roastDate : nil
        let otherBeans = (roastery.beans ?? []).filter { $0.uuid != bean?.uuid }
        let cleaned = CoffeeModel.cleanName(beanName)

        if otherBeans.contains(where: { CoffeeModel.cleanName($0.name) == cleaned }) {
            showWarning = true
            return
        }

        let saved: Bool
        if let bean {
            let unchanged = bean.name == cleaned && bean.colorName == colorName && bean.roastDate == newRoastDate
            saved = unchanged || model.updateBean(bean, name: beanName, colorName: colorName, roastDate: newRoastDate)
        } else {
            saved = model.addBean(name: beanName, colorName: colorName, roastDate: newRoastDate, to: roastery)
        }
        if saved {
            dismiss()
        }
    }
}

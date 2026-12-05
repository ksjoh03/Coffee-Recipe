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

    /// Nil when adding a new bean.
    let bean: Bean?

    @State private var beanName = ""
    @State private var roasteryName = ""
    @State private var knownRoasteries: [String] = []
    @FocusState private var roasteryFocused: Bool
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

                TextField("Roastery (optional)", text: $roasteryName)
                    .textBox()
                    .focused($roasteryFocused)
                    .accessibilityLabel("Roastery")
                    .accessibilityIdentifier("Roastery")
                    .onChange(of: roasteryName) { _, newValue in
                        roasteryName = TextHelper.limitChars(newValue, limit: 34)
                        showWarning = false
                    }

                if roasteryFocused && !suggestions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { name in
                                Button(name) {
                                    roasteryName = name
                                    roasteryFocused = false
                                }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                                .controlSize(.small)
                            }
                        }
                    }
                }

                if showWarning {
                    Text(duplicateMessage)
                        .font(.featuredText)
                        .foregroundStyle(.red)
                }

                Spacer().frame(height: 4)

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
                if let bean, model.deleteBean(bean) {
                    dismiss()
                }
            }
        } message: {
            Text("This also deletes the bean's recipes.")
        }
        .onAppear {
            beanName = bean?.name ?? ""
            roasteryName = bean?.roasteryName ?? ""
            knownRoasteries = model.roasteryNames()
            colorName = bean?.colorName ?? ""
            hasRoastDate = bean?.roastDate != nil
            roastDate = bean?.roastDate ?? Date()
        }
    }

    /// Past roastery names that start with or contain what's typed. All of them while the field is empty.
    private var suggestions: [String] {
        let typed = CoffeeModel.cleanName(roasteryName)
        let matches = typed.isEmpty
            ? knownRoasteries
            : knownRoasteries.filter { $0.localizedStandardContains(typed) }
        // Nothing to suggest when the name already matches exactly.
        return Array(matches.filter { $0.compare(typed, options: .caseInsensitive) != .orderedSame }.prefix(8))
    }

    private var duplicateMessage: String {
        CoffeeModel.cleanName(roasteryName).isEmpty
            ? "You already have a bean with this name and no roastery. Please choose a different name or add a roastery."
            : "You already have a bean with this name from this roastery. Please choose a different name."
    }

    private func save() {
        let newRoastDate = hasRoastDate ? roastDate : nil

        if model.isBeanNameTaken(beanName, roasteryName: roasteryName, excluding: bean) {
            showWarning = true
            return
        }

        let saved: Bool
        if let bean {
            let unchanged = bean.name == CoffeeModel.cleanName(beanName)
                && bean.colorName == colorName
                && bean.roastDate == newRoastDate
                && (bean.roasteryName ?? "") == CoffeeModel.cleanName(roasteryName)
            saved = unchanged || model.updateBean(bean, name: beanName, colorName: colorName, roastDate: newRoastDate, roasteryName: roasteryName)
        } else {
            saved = model.addBean(name: beanName, colorName: colorName, roastDate: newRoastDate, roasteryName: roasteryName)
        }
        if saved {
            dismiss()
        }
    }
}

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
    @State private var savedCount = 0
    /// Set once the bean is deleted, so closing the sheet doesn't try to save it.
    @State private var deleted = false

    private var isEditMode: Bool { bean != nil }

    /// Everything the form can change, to autosave when any of it does.
    private struct Fields: Equatable {
        var name: String, roastery: String, color: String, hasRoastDate: Bool, roastDate: Date
    }

    private var fields: Fields {
        Fields(name: beanName, roastery: roasteryName, color: colorName, hasRoastDate: hasRoastDate, roastDate: roastDate)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Bean name", text: $beanName)
                        .textBox()
                        .padding(.bottom, 10)
                        .onChange(of: beanName) { _, newValue in
                            beanName = TextHelper.limitChars(newValue, limit: 34)
                            showWarning = false
                        }

                    TextField("Roastery (optional)", text: $roasteryName)
                        .textBox(focus: $roasteryFocused)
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
                        Text(isEditMode ? "\(duplicateMessage) \(AutoSave.keptNote)" : duplicateMessage)
                            .font(.featuredText)
                            .foregroundStyle(.red)
                    } else if isEditMode && TextHelper.isBlank(beanName) {
                        Text("Enter a bean name. \(AutoSave.keptNote)")
                            .font(.featuredText)
                            .foregroundStyle(.red)
                    }

                    Spacer().frame(height: 4)

                    BeanColorRow(colorName: $colorName)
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

                    Group {
                        if isEditMode {
                            Button("Delete") {
                                showConfirmation = true
                            }
                            .buttonStyle(.action(.destructive))
                            // On the button, so iOS 26 and later open it from here, not mid-screen.
                            .confirmationDialog("Really delete?", isPresented: $showConfirmation, titleVisibility: .visible) {
                                Button("Yes, delete it", role: .destructive) {
                                    if let bean, model.deleteBean(bean) {
                                        deleted = true
                                        dismiss()
                                    }
                                }
                            } message: {
                                Text("This also deletes the bean's recipes.")
                            }
                        } else {
                            Button("Add") {
                                add()
                            }
                            .buttonStyle(.action())
                            .disabled(TextHelper.isBlank(beanName) || colorName.isEmpty)
                        }
                    }
                    .padding(.top, 10)
                }
                .sheetMargins()
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .navigationTitle(isEditMode ? "Edit Bean" : "Add Bean")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    ToolbarCloseButton()
                }
                if isEditMode {
                    SavedNoteToolbarItem(count: savedCount)
                }
            }
        }
        .task(id: fields) {
            guard isEditMode else { return }
            try? await Task.sleep(for: AutoSave.pause)
            guard !Task.isCancelled else { return }
            autosave()
        }
        // Closing right after a change still keeps it.
        .onDisappear {
            if isEditMode { autosave() }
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
        Self.suggestions(typed: roasteryName, known: knownRoasteries)
    }

    private var duplicateMessage: String {
        Self.duplicateMessage(roasteryName: roasteryName)
    }

    /// Up to 8 past roastery names containing what's typed, or all of them while it's empty.
    /// Nothing to suggest when the name already matches exactly.
    static func suggestions(typed: String, known: [String]) -> [String] {
        let typed = CoffeeModel.cleanName(typed)
        let matches = typed.isEmpty
            ? known
            : known.filter { $0.localizedStandardContains(typed) }
        return Array(matches.filter { $0.compare(typed, options: .caseInsensitive) != .orderedSame }.prefix(8))
    }

    static func duplicateMessage(roasteryName: String) -> String {
        CoffeeModel.cleanName(roasteryName).isEmpty
            ? "You already have a bean with this name and no roastery. Please choose a different name or add a roastery."
            : "You already have a bean with this name from this roastery. Please choose a different name."
    }

    /// True when saving wouldn't change the bean, so there's nothing to save.
    static func isUnchanged(_ bean: Bean, name: String, colorName: String, roastDate: Date?, roasteryName: String) -> Bool {
        bean.name == CoffeeModel.cleanName(name)
            && bean.colorName == colorName
            && bean.roastDate == roastDate
            && (bean.roasteryName ?? "") == CoffeeModel.cleanName(roasteryName)
    }

    private func add() {
        if model.isBeanNameTaken(beanName, roasteryName: roasteryName, excluding: nil) {
            showWarning = true
            return
        }
        if model.addBean(name: beanName, colorName: colorName, roastDate: hasRoastDate ? roastDate : nil, roasteryName: roasteryName) {
            dismiss()
        }
    }

    /// Saves the bean when it has a name, something changed, and the name isn't taken.
    private func autosave() {
        guard let bean, !deleted, !TextHelper.isBlank(beanName), !colorName.isEmpty else { return }
        let newRoastDate = hasRoastDate ? roastDate : nil
        if Self.isUnchanged(bean, name: beanName, colorName: colorName, roastDate: newRoastDate, roasteryName: roasteryName) {
            return
        }
        if model.isBeanNameTaken(beanName, roasteryName: roasteryName, excluding: bean) {
            showWarning = true
            return
        }
        if model.updateBean(bean, name: beanName, colorName: colorName, roastDate: newRoastDate, roasteryName: roasteryName) {
            savedCount += 1
        }
    }
}

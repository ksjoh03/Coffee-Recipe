//
//  EquipmentListView.swift
//  Coffee Recipe
//
//  The grinder, machine and dripper lists. They all work the same way.
//

import SwiftUI
import SwiftData

/// The grinders, shared by espresso and drip. Opened from a bean with that bean's mode,
/// tapping one switches the mode's grinder. Opened from Settings with no mode, tapping renames.
struct GrinderView: View {
    @Environment(CoffeeModel.self) private var model
    @Query(sort: \Grinder.name) private var grinders: [Grinder]
    let mode: BrewMode?

    var body: some View {
        EquipmentListView(
            title: "Grinders",
            noun: "grinder",
            plural: "grinders",
            icon: BrewMode.grinderIcon,
            kind: .grinder,
            mode: mode,
            footer: mode.map { "Tap one to use it for \($0.title.lowercased()). Espresso and drip share these grinders, and each remembers its own." }
                ?? "Espresso and drip share these grinders. Tap one to rename it; pick which one each uses from a bean.",
            items: grinders,
            recipeCount: { ($0.recipes ?? []).filter(\.isAlive).count },
            add: { model.addGrinder(named: $0, mode: mode, select: mode != nil) }
        )
    }
}

/// Espresso machines or drippers. Saved as `Tool`.
struct ToolView: View {
    @Environment(CoffeeModel.self) private var model
    @Query private var tools: [Tool]
    let mode: BrewMode

    init(mode: BrewMode) {
        self.mode = mode
        let raw = mode.rawValue
        _tools = Query(filter: #Predicate<Tool> { $0.modeRaw == raw }, sort: \Tool.name)
    }

    var body: some View {
        EquipmentListView(
            title: mode == .espresso ? "Espresso Machines" : "Drippers",
            noun: mode.toolNoun,
            plural: mode.toolPlural,
            icon: mode.toolIcon,
            kind: .tool,
            mode: mode,
            footer: "Tap one to switch to it. Each bean keeps a recipe for every grinder and \(mode.toolNoun) you use it with.",
            items: tools,
            recipeCount: { ($0.recipes ?? []).filter(\.isAlive).count },
            add: { model.addTool(named: $0, mode: mode) }
        )
    }
}

private struct EquipmentListView<Item: NamedModel>: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let title: String
    let noun: String
    let plural: String
    let icon: String
    let kind: SelectionKind
    /// Nil when opened from Settings to manage the shared grinders.
    let mode: BrewMode?
    let footer: String
    let items: [Item]
    let recipeCount: (Item) -> Int
    let add: (String) -> Bool

    @State private var editor: EditTarget<Item>?
    @State private var notice: String?

    var body: some View {
        let current = mode.flatMap { model.current(kind, in: items, mode: $0) }

        NavigationStack {
            List {
                if !items.isEmpty {
                    Section {
                        ForEach(items) { item in
                            row(item, isCurrent: item.uuid == current?.uuid)
                        }
                    } footer: {
                        Text(footer)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("No \(plural) yet", systemImage: icon)
                    } actions: {
                        Button("Add \(noun.capitalized)") {
                            editor = EditTarget(item: nil)
                        }
                        .buttonStyle(.action())
                        // With no description line, the button sits right under the title otherwise.
                        .padding(.top, 16)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    ToolbarCloseButton()
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editor = EditTarget(item: nil)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add \(noun)")
                }
            }
        }
        .noticeAlert($notice)
        .sheet(item: $editor) { target in
            EditNameView(
                title: target.item == nil ? "Add \(noun.capitalized)" : "Rename \(noun.capitalized)",
                placeholder: "\(noun.capitalized) name",
                initialName: target.item?.name ?? "",
                limit: 60,
                duplicateMessage: "You already have a \(noun) with this name. Please choose a different name.",
                isDuplicate: { model.isNameTaken($0, in: items, excluding: target.item) },
                onSave: { name in
                    if let item = target.item {
                        return model.rename(item, to: name)
                    }
                    return add(name)
                }
            )
            // The same height on every screen: room for the bar, the field and a warning.
            .presentationDetents([.height(220)])
            .saveErrorAlert()
        }
    }

    /// Which modes are using this item, such as "In use for espresso and drip".
    /// Only shown in Settings, where there's no single current one to check.
    private func usage(of item: Item) -> String? {
        EquipmentRules.usage(of: item, kind: kind, in: items, mode: mode, model: model)
    }

    /// A name with how many recipes use it, and a check on the current one.
    private func row(_ item: Item, isCurrent: Bool) -> some View {
        let recipes = EquipmentRules.recipeCountText(recipeCount(item))
        return Button {
            if let mode {
                model.select(kind, item.uuid, mode: mode)
                dismiss()
            } else {
                editor = EditTarget(item: item)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    // Explicit label colors: inside a button, .primary would turn into the tint.
                    Text(item.name)
                        .foregroundStyle(Color(.label))
                    Text([recipes, usage(of: item)].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))
                }
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .swipeActions(allowsFullSwipe: false) {
            Button("Delete") {
                delete(item)
            }
            .tint(.red)
        }
        .contextMenu {
            Button("Rename", systemImage: "pencil") {
                editor = EditTarget(item: item)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                delete(item)
            }
        }
    }

    private func delete(_ item: Item) {
        if let reason = EquipmentRules.deleteBlocker(
            for: item, kind: kind, in: items, mode: mode, noun: noun, recipeCount: recipeCount(item), model: model
        ) {
            notice = reason
            return
        }
        _ = model.delete(item)
    }
}

/// The equipment lists' rules, apart from the view so they can be tested.
@MainActor
enum EquipmentRules {

    /// "No recipes yet", "1 recipe", "3 recipes".
    static func recipeCountText(_ count: Int) -> String {
        count == 0 ? "No recipes yet" : "\(count) \(count == 1 ? "recipe" : "recipes")"
    }

    /// Which modes are using this item, such as "In use for espresso and drip".
    /// Only shown in Settings (no mode), where there's no single current one to check.
    static func usage<Item: NamedModel>(of item: Item, kind: SelectionKind, in items: [Item], mode: BrewMode?, model: CoffeeModel) -> String? {
        guard mode == nil else { return nil }
        let modes = BrewMode.allCases.filter { model.current(kind, in: items, mode: $0)?.uuid == item.uuid }
        guard !modes.isEmpty else { return nil }
        return "In use for " + modes.map { $0.title.lowercased() }.joined(separator: " and ")
    }

    /// Why an item can't be deleted, or nil when it can: it's current, or recipes use it.
    static func deleteBlocker<Item: NamedModel>(
        for item: Item, kind: SelectionKind, in items: [Item], mode: BrewMode?, noun: String, recipeCount: Int, model: CoffeeModel
    ) -> String? {
        // From Settings, an item either mode is using counts as current.
        let modes = mode.map { [$0] } ?? BrewMode.allCases
        if modes.contains(where: { model.current(kind, in: items, mode: $0)?.uuid == item.uuid }) {
            return "You cannot delete the current \(noun).\nPlease select another \(noun) as your current \(noun) and try again."
        }
        if recipeCount > 0 {
            return "You cannot delete this \(noun) because \(recipeCount) \(recipeCount == 1 ? "recipe uses" : "recipes use") it.\nDelete those recipes first."
        }
        return nil
    }
}

#if DEBUG
#Preview {
    GrinderView(mode: .espresso)
        .previewEnvironment()
}
#endif

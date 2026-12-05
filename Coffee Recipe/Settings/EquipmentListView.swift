//
//  EquipmentListView.swift
//  Coffee Recipe
//
//  The grinder, machine and dripper lists. They all work the same way.
//

import SwiftUI
import SwiftData

struct GrinderView: View {
    @Environment(CoffeeModel.self) private var model
    @Query private var grinders: [Grinder]
    let mode: BrewMode

    init(mode: BrewMode) {
        self.mode = mode
        let raw = mode.rawValue
        _grinders = Query(filter: #Predicate<Grinder> { $0.modeRaw == raw }, sort: \Grinder.name)
    }

    var body: some View {
        EquipmentListView(
            title: "\(mode.title) Grinders",
            noun: "grinder",
            plural: "grinders",
            icon: BrewMode.grinderIcon,
            kind: .grinder,
            mode: mode,
            items: grinders,
            recipeCount: { ($0.recipes ?? []).filter(\.isAlive).count },
            add: { model.addGrinder(named: $0, mode: mode) }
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
    let mode: BrewMode
    let items: [Item]
    let recipeCount: (Item) -> Int
    let add: (String) -> Bool

    @State private var editor: EditTarget<Item>?
    @State private var notice: String?

    var body: some View {
        let current = model.current(kind, in: items, mode: mode)

        NavigationStack {
            List {
                if !items.isEmpty {
                    Section {
                        ForEach(items) { item in
                            row(item, isCurrent: item.uuid == current?.uuid, current: current)
                        }
                    } footer: {
                        Text("Tap one to switch to it. Each bean keeps a recipe for every grinder and \(mode.toolNoun) you use it with.")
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
                        .buttonStyle(.borderedProminent)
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
            .presentationDetents([.fraction(0.2)])
            .saveErrorAlert()
        }
    }

    /// A name with how many recipes use it, and a check on the current one.
    private func row(_ item: Item, isCurrent: Bool, current: Item?) -> some View {
        let count = recipeCount(item)
        return Button {
            model.select(kind, item.uuid, mode: mode)
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    // Explicit label colors: inside a button, .primary would turn into the tint.
                    Text(item.name)
                        .foregroundStyle(Color(.label))
                    Text(count == 0 ? "No recipes yet" : "\(count) \(count == 1 ? "recipe" : "recipes")")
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
                delete(item, current: current)
            }
            .tint(.red)
        }
        .contextMenu {
            Button("Rename", systemImage: "pencil") {
                editor = EditTarget(item: item)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                delete(item, current: current)
            }
        }
    }

    private func delete(_ item: Item, current: Item?) {
        if item.uuid == current?.uuid {
            notice = "You cannot delete the current \(noun).\nPlease select another \(noun) as your current \(noun) and try again."
            return
        }
        let count = recipeCount(item)
        if count > 0 {
            notice = "You cannot delete this \(noun) because \(count) \(count == 1 ? "recipe uses" : "recipes use") it.\nDelete those recipes first."
            return
        }
        _ = model.delete(item)
    }
}

#if DEBUG
#Preview {
    GrinderView(mode: .espresso)
        .previewEnvironment()
}
#endif

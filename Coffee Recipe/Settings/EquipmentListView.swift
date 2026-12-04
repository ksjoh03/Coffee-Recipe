//
//  EquipmentListView.swift
//  Coffee Recipe
//
//  The grinder and tool lists. Both work the same way.
//

import SwiftUI
import SwiftData

struct GrinderView: View {
    @Environment(CoffeeModel.self) private var model
    @Query private var grinders: [Grinder]

    init(mode: BrewMode) {
        let raw = mode.rawValue
        _grinders = Query(filter: #Predicate<Grinder> { $0.modeRaw == raw }, sort: \Grinder.name)
    }

    var body: some View {
        EquipmentListView(
            title: "Grinder Selection",
            noun: "grinder",
            kind: .grinder,
            items: grinders,
            recipeCount: { $0.recipes?.count ?? 0 },
            add: { model.addGrinder(named: $0) }
        )
    }
}

struct ToolView: View {
    @Environment(CoffeeModel.self) private var model
    @Query private var tools: [Tool]

    init(mode: BrewMode) {
        let raw = mode.rawValue
        _tools = Query(filter: #Predicate<Tool> { $0.modeRaw == raw }, sort: \Tool.name)
    }

    var body: some View {
        EquipmentListView(
            title: "Tool Selection",
            noun: "tool",
            kind: .tool,
            items: tools,
            recipeCount: { $0.recipes?.count ?? 0 },
            add: { model.addTool(named: $0) }
        )
    }
}

private struct EquipmentListView<Item: NamedModel>: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let title: String
    let noun: String
    let kind: SelectionKind
    let items: [Item]
    let recipeCount: (Item) -> Int
    let add: (String) -> Bool

    @State private var editor: EditTarget<Item>?
    @State private var notice: String?

    var body: some View {
        let current = model.current(kind, in: items)

        ZStack {
            VStack {
                SheetHeader(title: title)

                VStack(alignment: .leading, spacing: 0) {
                    Divider()
                    HStack {
                        Button("+ Add new \(noun)") {
                            editor = EditTarget(item: nil)
                        }
                        .font(.smallHeading)
                        Spacer()
                    }
                    .padding(.vertical, 17)
                    Divider()

                    List {
                        ForEach(items) { item in
                            HStack {
                                Text(item.name)
                                    .foregroundStyle(.primary)
                                    .font(.bigHeading)
                                    .padding(.vertical, 15)
                                Spacer()
                                if item.uuid == current?.uuid {
                                    Image(systemName: "checkmark")
                                        .padding(.trailing, 10)
                                }
                            }
                            .contentShape(Rectangle())
                            .swipeActions(allowsFullSwipe: false) {
                                Button("Delete") {
                                    delete(item, current: current)
                                }
                                .tint(.red)
                            }
                            .onTapGesture {
                                model.select(kind, item.uuid)
                                dismiss()
                            }
                            .onLongPressGesture {
                                editor = EditTarget(item: item)
                            }
                        }
                        .listRowInsets(EdgeInsets())
                    }
                    .listStyle(.plain)
                }
                .padding(.horizontal, 30)
            }

            if let notice {
                NoticePopUp(message: notice) {
                    self.notice = nil
                }
            }
        }
        .sheet(item: $editor) { target in
            EditNameView(
                title: target.item == nil ? "Add \(noun.capitalized)" : "Edit \(noun.capitalized)",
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

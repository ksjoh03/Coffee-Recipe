//
//  RoasteryView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/21/25.
//

import SwiftUI
import SwiftData

struct RoasteryView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @Query private var roasteries: [Roastery]

    @State private var editor: EditTarget<Roastery>?
    @State private var notice: String?
    @State private var roasteryToDelete: Roastery?

    init(mode: BrewMode) {
        let raw = mode.rawValue
        _roasteries = Query(filter: #Predicate<Roastery> { $0.modeRaw == raw }, sort: \Roastery.name)
    }

    var body: some View {
        let current = model.current(.roastery, in: roasteries)

        ZStack {
            VStack {
                SheetHeader(title: "Roastery Selection")

                VStack(alignment: .leading, spacing: 0) {
                    Divider()
                    HStack {
                        Button("+ Add new roastery") {
                            editor = EditTarget(item: nil)
                        }
                        .font(.smallHeading)
                        Spacer()
                    }
                    .padding(.vertical, 17)
                    Divider()

                    List {
                        ForEach(roasteries) { roastery in
                            HStack {
                                Text(roastery.name)
                                    .foregroundStyle(.primary)
                                    .font(.bigHeading)
                                    .padding(.vertical, 15)
                                Spacer()
                                if roastery.uuid == current?.uuid {
                                    Image(systemName: "checkmark")
                                        .padding(.trailing, 10)
                                }
                            }
                            .contentShape(Rectangle())
                            .swipeActions(allowsFullSwipe: false) {
                                Button("Delete") {
                                    if roastery.uuid == current?.uuid {
                                        notice = "You cannot delete the current roastery.\nPlease select another roastery as your current roastery and try again."
                                    } else {
                                        roasteryToDelete = roastery
                                    }
                                }
                                .tint(.red)
                            }
                            .onTapGesture {
                                model.select(.roastery, roastery.uuid)
                                dismiss()
                            }
                            .onLongPressGesture {
                                editor = EditTarget(item: roastery)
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
        .confirmationDialog(
            "Delete \(roasteryToDelete?.name ?? "this roastery")?",
            isPresented: Binding(get: { roasteryToDelete != nil }, set: { if !$0 { roasteryToDelete = nil } }),
            titleVisibility: .visible,
            presenting: roasteryToDelete
        ) { roastery in
            Button("Delete Roastery", role: .destructive) {
                _ = model.delete(roastery)
            }
        } message: { roastery in
            let count = roastery.beans?.count ?? 0
            Text("This also deletes its \(count) \(count == 1 ? "bean" : "beans") and their recipes.")
        }
        .sheet(item: $editor) { target in
            EditNameView(
                title: target.item == nil ? "Add Roastery" : "Edit Roastery",
                placeholder: "Roastery name",
                initialName: target.item?.name ?? "",
                limit: 34,
                duplicateMessage: "You already have a roastery with this name. Please choose a different name.",
                isDuplicate: { model.isNameTaken($0, in: roasteries, excluding: target.item) },
                onSave: { name in
                    if let roastery = target.item {
                        return model.rename(roastery, to: name)
                    }
                    return model.addRoastery(named: name)
                }
            )
            .presentationDetents([.fraction(0.2)])
            .saveErrorAlert()
        }
    }
}

#if DEBUG
#Preview {
    RoasteryView(mode: .espresso)
        .previewEnvironment()
}
#endif

//
//  SettingsView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct SettingsView: View {

    @Environment(CoffeeModel.self) private var model

    @State private var equipment: EquipmentList?
    @State private var showImport = false
    @State private var exportedFile: ExportedFile?
    @State private var isExporting = false
    @State private var showDeleteAll = false
    @AppStorage(AppTips.generationKey, store: .standard) private var tipsGeneration = 0
    @State private var tipsShownAgain = false

    /// Which grinder, machine or dripper list is open.
    private struct EquipmentList: Identifiable {
        let kind: SelectionKind
        /// Nil for the grinders, which both modes share.
        let mode: BrewMode?
        var id: String { "\(mode?.rawValue ?? "shared").\(kind.rawValue)" }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row("Grinders", icon: BrewMode.grinderIcon) {
                        equipment = EquipmentList(kind: .grinder, mode: nil)
                    }
                    row("Espresso machines", icon: BrewMode.espresso.toolIcon) {
                        equipment = EquipmentList(kind: .tool, mode: .espresso)
                    }
                    row("Drippers", icon: BrewMode.drip.toolIcon) {
                        equipment = EquipmentList(kind: .tool, mode: .drip)
                    }
                } header: {
                    Text("Equipment")
                }

                Section {
                    LabeledContent {
                        Text(syncTitle)
                    } label: {
                        Label("iCloud sync", systemImage: "icloud")
                    }
                } footer: {
                    if let detail = syncDetail {
                        Text(detail)
                    }
                }

                Section {
                    row("Export backup", icon: "square.and.arrow.up", showsChevron: false) {
                        export()
                    }
                    .disabled(isExporting)
                    row("Import backup", icon: "square.and.arrow.down", showsChevron: false) {
                        showImport = true
                    }
                } header: {
                    Text("Backup")
                }

                Section {
                    row("Show tips again", icon: "lightbulb", showsChevron: false) {
                        tipsGeneration += 1
                        tipsShownAgain = true
                    }
                    .disabled(tipsShownAgain)
                } header: {
                    Text("Help")
                } footer: {
                    Text(tipsShownAgain
                         ? "Done. Each tip shows again next to its button."
                         : "Shows the tips next to the app's buttons once more.")
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteAll = true
                    } label: {
                        Label("Delete all data", systemImage: "trash")
                            .foregroundStyle(.red)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
        }
        .sheet(item: $equipment) { list in
            Group {
                if list.kind == .grinder {
                    GrinderView(mode: list.mode)
                } else {
                    ToolView(mode: list.mode ?? .espresso)
                }
            }
            .saveErrorAlert()
        }
        .sheet(item: $exportedFile) { file in
            ShareSheet(items: [file.url])
                .presentationDetents([.medium, .large])
        }
        .backupImport(isPresented: $showImport)
        .sheet(isPresented: $showDeleteAll) {
            DeleteAllDataView()
                .saveErrorAlert()
        }
    }

    /// A tappable row with an icon, and an arrow when it opens a list.
    private func row(_ title: String, icon: String, showsChevron: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                // Explicit label colors: inside a button, .primary would turn into the tint.
                Label {
                    Text(title).foregroundStyle(Color(.label))
                } icon: {
                    Image(systemName: icon)
                }
                Spacer()
                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(.tertiaryLabel))
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
    }

    private var syncTitle: String {
        switch model.syncStatus {
        case .checking: return "Checking…"
        case .on: return "On"
        case .signedOut: return "Off"
        case .storageFull: return "Paused"
        case .unavailable: return "Unavailable"
        case .off: return "Off"
        }
    }

    private var syncDetail: String? {
        switch model.syncStatus {
        case .signedOut:
            return "Sign in to iCloud in the Settings app to sync with your other devices. Your data is saved on this device."
        case .storageFull:
            return "Your iCloud storage is full. Your data is still saved on this device."
        case .unavailable:
            return "iCloud isn't available right now. Your data is saved on this device."
        default:
            return nil
        }
    }

    private func export() {
        isExporting = true
        Task {
            try? await Task.sleep(for: .milliseconds(50))
            if let url = model.makeBackupFile() {
                exportedFile = ExportedFile(url: url)
            }
            isExporting = false
        }
    }
}

#if DEBUG
#Preview {
    SettingsView()
        .previewEnvironment()
}
#endif

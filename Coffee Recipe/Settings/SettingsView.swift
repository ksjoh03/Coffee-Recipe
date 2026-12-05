//
//  SettingsView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI

struct SettingsView: View {

    @Environment(CoffeeModel.self) private var model

    @State private var showGrinder = false
    @State private var showTool = false
    @State private var showImport = false
    @State private var exportedFile: ExportedFile?
    @State private var isExporting = false
    @State private var showDeleteAll = false

    var body: some View {
        @Bindable var model = model

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Settings")
                    .font(.screenHeading)
                    .foregroundStyle(.primary)
                    .padding(.bottom, 20)

                Divider()
                    .padding(.bottom, 20)

                Text("Change extraction mode")
                    .font(.smallHeading)
                    .foregroundStyle(.primary)
                    .padding(.bottom, 16)

                Picker("Extraction mode", selection: $model.currentMode) {
                    ForEach(BrewMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .frame(width: 200)
                .padding(.bottom, 20)

                Divider()
                    .padding(.bottom, 20)

                Button {
                    showGrinder = true
                } label: {
                    DrillInRow(title: "Change or Edit grinder")
                }

                Divider()
                    .padding(.bottom, 20)

                Button {
                    showTool = true
                } label: {
                    DrillInRow(title: "Change or Edit extraction tool")
                }

                Divider()
                    .padding(.bottom, 20)

                syncRow

                Divider()
                    .padding(.bottom, 20)

                Button {
                    export()
                } label: {
                    DrillInRow(title: "Export backup")
                }
                .disabled(isExporting)

                Divider()
                    .padding(.bottom, 20)

                Button {
                    showImport = true
                } label: {
                    DrillInRow(title: "Import backup")
                }

                Divider()
                    .padding(.bottom, 20)

                Button {
                    showDeleteAll = true
                } label: {
                    DrillInRow(title: "Delete all data", color: .red)
                }

                Divider()
            }
            .padding(30)
        }
        .sheet(isPresented: $showGrinder) {
            GrinderView(mode: model.currentMode)
                .saveErrorAlert()
        }
        .sheet(isPresented: $showTool) {
            ToolView(mode: model.currentMode)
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

    private var syncRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("iCloud sync")
                    .font(.smallHeading)
                    .foregroundStyle(.primary)
                Spacer()
                Text(syncTitle)
                    .font(.mainText)
                    .foregroundStyle(Color.hintGray)
            }
            if let detail = syncDetail {
                Text(detail)
                    .font(.featuredText)
                    .foregroundStyle(Color.hintGray)
            }
        }
        .padding(.bottom, 20)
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

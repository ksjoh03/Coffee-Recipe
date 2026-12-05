//
//  SharedViews.swift
//  Coffee Recipe
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

extension Color {
    /// The gray used for hints and secondary text.
    static let hintGray = Color(red: 149/255, green: 149/255, blue: 149/255)
}

extension View {
    /// The filled text field style used by every text field.
    func textBox() -> some View {
        self
            .font(.body)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    /// Shows an alert when a change could not be saved.
    func saveErrorAlert() -> some View {
        modifier(SaveErrorAlert())
    }

    /// Shows a message with an OK button, such as when a delete isn't allowed.
    func noticeAlert(_ message: Binding<String?>) -> some View {
        alert(
            "Can't delete",
            isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }

    /// Picks a backup file, confirms, and replaces all data with it.
    func backupImport(isPresented: Binding<Bool>) -> some View {
        modifier(BackupImportFlow(isPickingFile: isPresented))
    }
}

/// Something being added (item is nil) or edited in a sheet.
struct EditTarget<Item>: Identifiable {
    let id = UUID()
    let item: Item?
}

/// The close button and title at the top of a sheet.
struct SheetHeader: View {
    let title: String

    var body: some View {
        HStack {
            SheetCloseButton()
                .frame(width: 44, height: 44)

            Spacer()

            Text(title)
                .foregroundStyle(.primary)
                .font(.headline)
                .padding(.trailing, 44)

            Spacer()
        }
        .padding(16)
        .padding(.bottom, 20)
    }
}

/// Closes the sheet: the system glass button on iOS 26 and later; the original gray circle before that.
struct SheetCloseButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                Button(role: .close) {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            } else {
                Button {
                    dismiss()
                } label: {
                    ZStack {
                        Circle()
                            .frame(width: 44)
                            .foregroundStyle(Color("Gray Sheet Button"))
                        Image("Xmark")
                    }
                }
            }
        }
        .accessibilityLabel("Close")
        .accessibilityIdentifier("close-sheet") // Tests: iOS adds its own "Close" to an active search bar.
    }
}

/// Closes a sheet from its navigation bar. The bar draws the glass on iOS 26 and later.
struct ToolbarCloseButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                Button(role: .close) {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
            } else {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                }
            }
        }
        .accessibilityLabel("Close")
        .accessibilityIdentifier("close-sheet") // Tests: iOS adds its own "Close" to an active search bar.
    }
}

private struct SaveErrorAlert: ViewModifier {
    @Environment(CoffeeModel.self) private var model

    func body(content: Content) -> some View {
        content.alert(
            "Something went wrong",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}

private struct BackupImportFlow: ViewModifier {
    @Environment(CoffeeModel.self) private var model
    @Binding var isPickingFile: Bool

    @State private var pending: BackupFile?
    @State private var problem: String?
    @State private var isWorking = false
    @State private var finished = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    do {
                        pending = try model.readBackup(at: url)
                    } catch {
                        problem = error.localizedDescription
                    }
                case .failure(let error):
                    problem = error.localizedDescription
                }
            }
            .confirmationDialog(
                "Replace all your data?",
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible,
                presenting: pending
            ) { backup in
                Button("Replace All Data", role: .destructive) {
                    restore(backup)
                }
                Button("Cancel", role: .cancel) {}
            } message: { backup in
                Text(confirmationMessage(for: backup))
            }
            .alert(
                "Couldn't import the backup",
                isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text((problem ?? "") + " Your current data hasn't changed.")
            }
            .alert("Backup imported", isPresented: $finished) {
                Button("OK", role: .cancel) {}
            }
            .overlay {
                if isWorking {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        ProgressView("Importing…")
                            .padding(24)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 15))
                    }
                }
            }
    }

    private func confirmationMessage(for backup: BackupFile) -> String {
        let place = model.cloudSyncEnabled
            ? "on this device and on your other devices signed in to iCloud"
            : "on this device"
        return "This backup has \(backup.summary). It will replace everything in Coffee Recipe \(place). This can't be undone."
    }

    private func restore(_ backup: BackupFile) {
        isWorking = true
        Task {
            // Let the progress indicator appear before the work starts.
            try? await Task.sleep(for: .milliseconds(50))
            let succeeded = model.restore(backup)
            isWorking = false
            finished = succeeded
        }
    }
}

/// The system share sheet, for exporting a backup file.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ExportedFile: Identifiable {
    let id = UUID()
    let url: URL
}

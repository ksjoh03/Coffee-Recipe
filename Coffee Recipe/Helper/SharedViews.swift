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
    /// The rounded text box style used by every text field.
    func textBox() -> some View {
        self
            .font(.mainText)
            .padding(10)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color("Gray Text Box"))
            )
    }

    /// Shows an alert when a change could not be saved.
    func saveErrorAlert() -> some View {
        modifier(SaveErrorAlert())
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
    @Environment(\.dismiss) private var dismiss
    let title: String

    var body: some View {
        HStack {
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
            .accessibilityLabel("Close")

            Spacer()

            Text(title)
                .foregroundStyle(.primary)
                .font(.system(size: 17, weight: .semibold))
                .padding(.trailing, 44)

            Spacer()
        }
        .padding(16)
        .padding(.bottom, 20)
    }
}

/// The dimmed pop-up with an OK button, used when a delete isn't allowed.
struct NoticePopUp: View {
    @Environment(\.colorScheme) private var colorScheme
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        VStack {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 15)
                    .foregroundStyle(colorScheme == .dark ? Color("Gray Card") : .white)

                VStack(alignment: .center, spacing: 0) {
                    Spacer()
                    Text(message)
                        .multilineTextAlignment(.center)
                        .padding(10)
                    Spacer()
                    Divider()
                        .padding(.horizontal, 5)
                    Button("OK") {
                        onDismiss()
                    }
                    .buttonStyle(.borderless)
                    .padding(.vertical, 15)
                }
            }
            .frame(height: 190)
            .padding(.horizontal, 30)
            Spacer()
        }
        .background(
            Color.black.opacity(0.65)
                .ignoresSafeArea()
                .onTapGesture {
                    onDismiss()
                }
        )
    }
}

/// A settings row with a title and the drill-in arrow.
struct DrillInRow: View {
    let title: String
    var color: Color = .primary

    var body: some View {
        HStack {
            Text(title)
                .font(.smallHeading)
                .foregroundStyle(color)
            Spacer()
            Image("Drill-in")
        }
        .contentShape(Rectangle())
        .padding(.bottom, 20)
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

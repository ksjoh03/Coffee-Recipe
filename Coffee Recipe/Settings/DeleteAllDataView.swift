//
//  DeleteAllDataView.swift
//  Coffee Recipe
//
//  Deletes every saved item so the app starts fresh. It takes several deliberate steps:
//  read the warning, type a sentence, then confirm once more.
//

import SwiftUI

struct DeleteAllDataView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// The sentence the user must type before Delete is allowed.
    static let phrase = "I agree to delete all data"

    private enum Step {
        case warning, typePhrase
    }

    @State private var step = Step.warning
    @State private var typed = ""
    @State private var counts: DataCounts?
    @State private var showFinalConfirmation = false
    @State private var exportedFile: ExportedFile?
    @State private var isWorking = false

    /// Case and spaces at the ends don't matter; the words do.
    static func matchesPhrase(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .compare(phrase, options: .caseInsensitive) == .orderedSame
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: "Delete All Data")

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch step {
                    case .warning:
                        warning
                    case .typePhrase:
                        typePhrase
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onAppear {
            counts = model.dataCounts()
        }
        .alert("Delete all data?", isPresented: $showFinalConfirmation) {
            Button("Delete", role: .destructive) {
                deleteEverything()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This is the last step. Your data will be gone for good.")
        }
        .sheet(item: $exportedFile) { file in
            ShareSheet(items: [file.url])
                .presentationDetents([.medium, .large])
        }
        .overlay {
            if isWorking {
                ZStack {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    ProgressView("Deleting…")
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 15))
                }
            }
        }
        .interactiveDismissDisabled(isWorking)
    }

    // MARK: - Step 1: what will be deleted

    @ViewBuilder
    private var warning: some View {
        Image(systemName: "exclamationmark.triangle.fill")
            .font(.system(size: 44))
            .foregroundStyle(.red)
            .accessibilityHidden(true)

        Text("This deletes everything in Coffee Recipe")
            .font(.bigHeading)
            .foregroundStyle(.primary)

        if let counts, counts.isEmpty {
            Text("There's nothing saved to delete.")
                .font(.mainText)
                .foregroundStyle(.primary)
        } else {
            if let counts {
                Text("You have \(counts.summary).")
                    .font(.mainText)
                    .foregroundStyle(.primary)
            }

            Text(placeText)
                .font(.mainText)
                .foregroundStyle(.primary)

            Text("This can't be undone. If you might want your data back later, export a backup first and keep the file somewhere safe.")
                .font(.mainText)
                .foregroundStyle(.primary)

            Button {
                export()
            } label: {
                Text("Export Backup First")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 20))
            .controlSize(.large)
            .padding(.top, 8)

            Button {
                typed = ""
                step = .typePhrase
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 20))
            .controlSize(.large)
            .tint(.red)
        }
    }

    private var placeText: String {
        if model.cloudSyncEnabled {
            return "It will be deleted from this device, from iCloud, and from your other devices signed in to the same Apple Account."
        }
        return "It will be deleted from this device."
    }

    // MARK: - Step 2: type the sentence

    @ViewBuilder
    private var typePhrase: some View {
        Text("Type this sentence to confirm")
            .font(.bigHeading)
            .foregroundStyle(.primary)

        Text(Self.phrase)
            .font(.smallHeading)
            .foregroundStyle(.red)
            .textSelection(.disabled)

        TextField("Type the sentence here", text: $typed)
            .textBox()
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .accessibilityLabel("Confirmation sentence")
            .accessibilityIdentifier("Confirmation sentence")

        Button(role: .destructive) {
            showFinalConfirmation = true
        } label: {
            Text("Delete All Data")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 20))
        .controlSize(.large)
        .tint(.red)
        .disabled(!Self.matchesPhrase(typed))
        .padding(.top, 8)

        Button {
            step = .warning
        } label: {
            Text("Back")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 20))
        .controlSize(.large)
    }

    // MARK: - Actions

    private func export() {
        Task {
            try? await Task.sleep(for: .milliseconds(50))
            if let url = model.makeBackupFile() {
                exportedFile = ExportedFile(url: url)
            }
        }
    }

    private func deleteEverything() {
        isWorking = true
        Task {
            // Let the progress indicator appear before the work starts.
            try? await Task.sleep(for: .milliseconds(50))
            let succeeded = model.deleteAllData()
            isWorking = false
            if succeeded {
                dismiss()
            }
        }
    }
}

#if DEBUG
#Preview {
    DeleteAllDataView()
        .previewEnvironment()
}
#endif

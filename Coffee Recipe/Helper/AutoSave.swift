//
//  AutoSave.swift
//  Coffee Recipe
//
//  Edit screens save on their own: a moment after typing stops, and again when the sheet
//  closes. A small "Saved" note in the navigation bar shows each time it happens.
//

import SwiftUI

enum AutoSave {
    /// How long typing has to pause before an edit screen saves, so half-typed values
    /// like the "1" of "15" aren't saved and synced.
    static let pause: Duration = .milliseconds(800)

    /// Added to a message about something to fix on an edit screen.
    static let keptNote = "Your last saved version is kept."
}

/// "✓ Saved", shown for a moment each time `count` goes up.
struct SavedNote: View {
    let count: Int

    @State private var visible = false

    var body: some View {
        Label("Saved", systemImage: "checkmark")
            .font(.footnote.weight(.medium))
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)
            .fixedSize()
            .opacity(visible ? 1 : 0)
            .accessibilityHidden(!visible)
            .task(id: count) {
                guard count > 0 else { return }
                withAnimation(.easeOut(duration: 0.2)) { visible = true }
                AccessibilityNotification.Announcement("Saved").post()
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                withAnimation(.easeIn(duration: 0.4)) { visible = false }
            }
    }
}

/// The "Saved" note at the trailing end of an edit sheet's navigation bar, with no glass
/// behind it on iOS 26 and later, so it reads as a status rather than a button.
struct SavedNoteToolbarItem: ToolbarContent {
    let count: Int

    var body: some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarTrailing) {
                SavedNote(count: count)
            }
            .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                SavedNote(count: count)
            }
        }
    }
}

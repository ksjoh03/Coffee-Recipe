//
//  GettingStartedView.swift
//  Coffee Recipe
//
//  The setup checklist a new user sees on Home: in full before the first bean,
//  then as one line above the beans until the first brew.
//

import SwiftUI
import SwiftData

/// The four setup steps, worked out from what's saved.
struct SetupSteps {
    let hasBean: Bool
    let hasEquipment: Bool
    let hasRecipe: Bool

    struct Step {
        let title: String
        /// What to do next, shown on Home's one-line checklist.
        let next: String
        let isDone: Bool
    }

    var all: [Step] {
        [
            Step(title: "Add a bean", next: "Add a bean", isDone: hasBean),
            Step(title: "Name your grinder and dripper", next: "Open a bean to add equipment", isDone: hasEquipment),
            Step(title: "Save a recipe", next: "Open a bean to save a recipe", isDone: hasRecipe),
            // Done when the finish screen shows; the checklist then says "You're all set" instead.
            Step(title: "Brew with the timer", next: "Start the timer on a drip recipe", isDone: false),
        ]
    }

    var doneCount: Int { all.filter(\.isDone).count }
    var nextIndex: Int? { all.firstIndex { !$0.isDone } }
}

/// Reads what's saved, for the steps.
private struct SetupQueries: DynamicProperty {
    @Query private var beans: [Bean]
    @Query private var grinders: [Grinder]
    @Query private var tools: [Tool]
    @Query private var recipes: [Recipe]

    var steps: SetupSteps {
        SetupSteps(
            hasBean: beans.contains(where: \.isAlive),
            hasEquipment: grinders.contains(where: \.isAlive) && tools.contains(where: \.isAlive),
            hasRecipe: recipes.contains(where: \.isAlive)
        )
    }
}

/// The checklist in place of the empty Home screen. It shows only the step to do now,
/// with the rest as one line of text: a list of steps with circles looked like options to pick.
struct GettingStartedList: View {
    @Environment(CoffeeModel.self) private var model
    private var queries = SetupQueries()

    let onAddBean: () -> Void
    let onImport: () -> Void

    var body: some View {
        let steps = queries.steps
        // Shown only while there are no beans, so the step to do now is always adding one.
        let laterSteps = steps.all.dropFirst().filter { !$0.isDone }.map(\.title.lowercasedFirst)

        ScrollView {
            VStack(spacing: 0) {
                Image(systemName: "cup.and.saucer")
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                Text("Brew your first cup")
                    .font(.title2.weight(.bold))
                    .padding(.top, 10)

                Text(model.syncStatus == .on
                     ? "Four steps, about two minutes. Your beans from other devices may take a minute to appear."
                     : "Four steps, about two minutes.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)

                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Step 1 of \(steps.all.count)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text("Add a bean")
                            .font(.headline)
                        Text("The coffee you're brewing, and who roasted it.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)

                    Button("Add a Bean", action: onAddBean)
                        .buttonStyle(.action())
                        .padding(.top, 14)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.top, 20)

                if !laterSteps.isEmpty {
                    Text("Then: \(laterSteps.formatted(.list(type: .and))).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                        .padding(.top, 12)
                }

                Button("Import Backup", action: onImport)
                    .padding(.top, 24)
            }
            .frame(maxWidth: 360)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            // Centered on the screen when it fits, scrolling when it doesn't (a phone on its side).
            .containerRelativeFrame(.vertical, alignment: .center) { length, _ in length }
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// One line above the beans while the checklist is still going.
struct GettingStartedBanner: View {
    @Environment(CoffeeModel.self) private var model
    private var queries = SetupQueries()

    var body: some View {
        let steps = queries.steps
        let total = steps.all.count

        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: CGFloat(steps.doneCount) / CGFloat(total))
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 30, height: 30)
            .animation(.easeOut(duration: 0.4), value: steps.doneCount)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text("Get started · \(steps.doneCount) of \(total)")
                    .font(.subheadline.weight(.semibold))
                if let next = steps.nextIndex {
                    Text("Next: \(steps.all[next].next.lowercasedFirst)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            CloseBannerButton(label: "Hide checklist") { model.closeGettingStarted() }
        }
        .bannerStyle()
    }
}

/// After the first brew.
struct AllSetBanner: View {
    @Environment(CoffeeModel.self) private var model

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 30))
                .foregroundStyle(.green)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text("You're all set")
                    .font(.subheadline.weight(.semibold))
                Text("Enjoy your coffee.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Spacer(minLength: 0)

            CloseBannerButton(label: "Close") { model.closeGettingStarted() }
        }
        .bannerStyle()
    }
}

private struct CloseBannerButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier("close-banner") // Tests: sheets' close buttons are also called "Close".
    }
}

private extension View {
    func bannerStyle() -> some View {
        padding(.leading, 12)
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .transition(.opacity)
    }
}

extension String {
    /// "Add a bean" → "add a bean".
    var lowercasedFirst: String {
        prefix(1).lowercased() + dropFirst()
    }
}

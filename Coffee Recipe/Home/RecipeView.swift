//
//  RecipeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/21/25.
//

import SwiftUI
import SwiftData
import UIKit
import TipKit

/// A bean's recipe, with a switch between espresso and drip.
struct RecipeView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let bean: Bean
    @State private var mode: BrewMode
    /// Kept here, not in the mode's view, so switching modes doesn't start the tips over.
    @State private var tips = AppTips.beanPageTips()
    @AppStorage(AppTips.generationKey, store: .standard) private var tipsGeneration = 0
    @AppStorage(AppTips.skippedGenerationKey, store: .standard) private var skippedTipsGeneration = -1

    init(bean: Bean, startMode: BrewMode) {
        self.bean = bean
        _mode = State(initialValue: startMode)
    }

    var body: some View {
        // The bean can be deleted while this is open, by an import or a sync merge.
        if bean.isAlive {
            // Each mode has its own grinders and tools, so switching rebuilds the content.
            RecipeModeView(bean: bean, mode: $mode, tips: tipsGeneration == skippedTipsGeneration ? nil : tips)
                .id(mode)
                .onChange(of: mode) { _, newMode in
                    // The next bean opens in the mode used last.
                    model.currentMode = newMode
                    BrewMethodTip().invalidate(reason: .actionPerformed)
                }
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }
}

private struct RecipeModeView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let bean: Bean
    @Binding var mode: BrewMode
    /// Nil when the tips were skipped, after an import or a sync.
    let tips: TipGroup?

    @Query private var grinders: [Grinder]
    @Query private var tools: [Tool]

    @State private var editor: EditTarget<Recipe>?
    @State private var showGrinders = false
    @State private var showTools = false
    @State private var phase: TimerPhase = .idle
    /// Seconds left in the running step.
    @State private var remaining = 0

    enum TimerPhase: Equatable {
        case idle
        /// Waiting for a tap to start this step.
        case prompt(Int)
        case running(Int, end: Date)
        case finished
    }

    init(bean: Bean, mode: Binding<BrewMode>, tips: TipGroup?) {
        self.bean = bean
        _mode = mode
        self.tips = tips
        let raw = mode.wrappedValue.rawValue
        // Grinders are shared by both modes; machines and drippers belong to one.
        _grinders = Query(sort: \Grinder.name)
        _tools = Query(filter: #Predicate<Tool> { $0.modeRaw == raw }, sort: \Tool.name)
    }

    private var grinder: Grinder? { model.current(.grinder, in: grinders, mode: mode) }
    private var tool: Tool? { model.current(.tool, in: tools, mode: mode) }
    private var recipe: Recipe? { bean.recipe(grinder: grinder, tool: tool) }
    private var steps: [PourStep] { mode == .drip ? (recipe?.sortedPours ?? []) : [] }

    /// "Stumptown · 12 days since roast", or whichever part exists.
    private var subtitle: String? {
        let parts = [bean.roasteryName, bean.roastAgeText()].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let subtitle {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.top, -12)
                        }

                        Picker("Brew method", selection: $mode) {
                            ForEach(BrewMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .disabled(phase != .idle)

                        // The bean page's tips are inline, not popovers: iOS put a popover above
                        // the switch, over the bean's name, and skipped one that came due while
                        // a sheet was closing.
                        if let tip = tips?.currentTip as? BrewMethodTip {
                            TipView(tip, arrowEdge: .top)
                                .tipBackground(Color(.secondarySystemGroupedBackground))
                                .padding(.top, -10)
                        }

                        if grinders.isEmpty || tools.isEmpty {
                            EquipmentSetupView(
                                mode: mode,
                                needsGrinder: grinders.isEmpty,
                                needsTool: tools.isEmpty,
                                existingGrinder: grinder?.name
                            )
                            // A new view per mode, so typed names don't carry over.
                            .id(mode)
                        } else {
                            equipmentChips

                            if let tip = tips?.currentTip as? EquipmentTip {
                                TipView(tip, arrowEdge: .top)
                                    .tipBackground(Color(.secondarySystemGroupedBackground))
                                    .padding(.top, -10)
                            }

                            if let recipe {
                                recipeDetails(recipe)
                            } else {
                                noRecipe
                            }
                        }
                    }
                    .padding(.horizontal, 16) // Lines up with the large title.
                    .padding(.bottom, 30)
                }
                .scrollDismissesKeyboard(.interactively)
                .background(Color(.systemGroupedBackground))
                .navigationTitle(bean.name)
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        ToolbarCloseButton()
                    }
                    if let recipe {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Edit") {
                                editor = EditTarget(item: recipe)
                            }
                            .disabled(phase != .idle)
                        }
                    }
                }
            }
            // The timer covers the recipe, so VoiceOver shouldn't reach it underneath.
            .accessibilityHidden(phase != .idle)

            timerOverlay
        }
        // While brewing, a swipe down (or, on a big screen, a tap outside the card)
        // mustn't close the bean and end the brew. Cancel or the finish screen ends it first.
        .interactiveDismissDisabled(phase != .idle)
        .sheet(item: $editor) { target in
            if let grinder, let tool {
                EditRecipeView(bean: bean, mode: mode, grinder: grinder, tool: tool, recipe: target.item)
                    .presentationDetents(mode == .espresso ? [.fraction(0.75), .large] : [.large])
                    .saveErrorAlert()
            }
        }
        .sheet(isPresented: $showGrinders) {
            GrinderView(mode: mode)
                .saveErrorAlert()
        }
        .sheet(isPresented: $showTools) {
            ToolView(mode: mode)
                .saveErrorAlert()
        }
        .task(id: phase) {
            guard case .running(let index, let end) = phase else { return }
            while !Task.isCancelled {
                let left = Int(ceil(end.timeIntervalSinceNow))
                if left <= 0 {
                    finishStep(index)
                    return
                }
                remaining = left
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
        .onChange(of: phase) { _, newPhase in
            // Keep the screen awake only while brewing.
            UIApplication.shared.isIdleTimerDisabled = newPhase != .idle
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        #if DEBUG
        .onAppear {
            SpeedLog.end("Open a bean's recipe")
        }
        #endif
    }

    // MARK: - Equipment

    /// The grinder and the machine or dripper. Tapping one opens its list, to switch or add one.
    private var equipmentChips: some View {
        HStack(spacing: 8) {
            chip(icon: BrewMode.grinderIcon, name: grinder?.name ?? "Grinder", label: "Grinder") { showGrinders = true }
            chip(icon: mode.toolIcon, name: tool?.name ?? mode.toolNoun.capitalized, label: mode.toolNoun.capitalized) { showTools = true }
            Spacer(minLength: 0)
        }
    }

    private func chip(icon: String, name: String, label: String, action: @escaping () -> Void) -> some View {
        Button {
            EquipmentTip().invalidate(reason: .actionPerformed)
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.footnote)
                Text(name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .tint(.primary)
        .disabled(phase != .idle)
        .accessibilityLabel("\(label): \(name)")
        .accessibilityHint("Choose a different \(label.lowercased())")
    }

    private var noRecipe: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.clipboard")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("No \(mode.title.lowercased()) recipe yet")
                .font(.headline)
            Text("Add one for \(grinder?.name ?? "this grinder") and \(tool?.name ?? "this \(mode.toolNoun)").")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Add Recipe") {
                editor = EditTarget(item: nil)
            }
            .buttonStyle(.action())
            .disabled(grinder == nil || tool == nil)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Recipe details

    @ViewBuilder
    private func recipeDetails(_ recipe: Recipe) -> some View {
        // The values checked while brewing, in order.
        HStack(spacing: 6) {
            tile("Dose", "\(NumberText.format(recipe.dose))g")
            if mode == .espresso {
                if let yieldGrams = recipe.yieldGrams {
                    arrow
                    tile("Yield", "\(NumberText.format(yieldGrams))g")
                }
                if let seconds = recipe.targetShotSeconds {
                    arrow
                    tile("Time", "\(seconds)s")
                }
            } else {
                let water = steps.reduce(0) { $0 + $1.grams }
                if water > 0 {
                    arrow
                    tile("Water", "\(NumberText.format(water))g")
                }
                if let celsius = recipe.waterTemperatureCelsius {
                    tile("Temp", TemperatureText.format(celsius: celsius))
                }
            }
        }

        HStack(spacing: 8) {
            tile("Grind level", recipe.grindText)
            if let ratio = recipe.ratio(for: mode) {
                tile("Ratio", NumberText.ratio(ratio))
                    .frame(maxWidth: 120)
            }
        }

        if !steps.isEmpty {
            pourSteps
        }

        if !recipe.notes.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(recipe.notes)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var arrow: some View {
        Image(systemName: "arrow.right")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }

    private func tile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    /// The pour steps, with the timer's Start and Cancel.
    private var pourSteps: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Pours")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.bottom, 6)

            ForEach(Array(steps.enumerated()), id: \.element.uuid) { index, step in
                if index > 0 {
                    Divider()
                }
                DripRecipeDetail(
                    title: step.title,
                    grams: step.grams,
                    total: steps.prefix(index + 1).reduce(0) { $0 + $1.grams },
                    seconds: secondsShown(for: index, step: step),
                    state: state(for: index)
                )
            }

            if phase == .idle, let tip = tips?.currentTip as? StartTimerTip {
                TipView(tip, arrowEdge: .bottom)
                    .tipBackground(Color(.systemGroupedBackground))
                    .padding(.top, 12)
            }

            // A full-width button, easy to hit with a kettle in the other hand.
            Group {
                if phase == .idle {
                    Button {
                        StartTimerTip().invalidate(reason: .actionPerformed)
                        BrewFeedback.prepare()
                        phase = .prompt(0)
                    } label: {
                        Label("Start", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                } else {
                    Button(role: .destructive) {
                        phase = .idle
                    } label: {
                        Text("Cancel")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .padding(.top, 12)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Timer

    /// The pour on screen, whether waiting for the tap or running.
    private var activeStep: (index: Int, remaining: Int?)? {
        switch phase {
        case .prompt(let index) where steps.indices.contains(index):
            return (index, nil)
        case .running(let index, _) where steps.indices.contains(index):
            return (index, remaining)
        default:
            return nil
        }
    }

    @ViewBuilder
    private var timerOverlay: some View {
        if let active = activeStep {
            let step = steps[active.index]
            // One view for waiting and pouring, so the ring carries on between them.
            BrewTimerView(
                stepName: step.promptName.prefix(1).uppercased() + step.promptName.dropFirst(),
                stepNumber: active.index + 1,
                stepCount: steps.count,
                before: steps.prefix(active.index).reduce(0) { $0 + $1.grams },
                grams: step.grams,
                seconds: step.seconds,
                recipeTotal: steps.reduce(0) { $0 + $1.grams },
                remaining: active.remaining,
                startLabel: "Tap the screen to start your \(step.promptName)",
                onStart: { startStep(active.index) },
                onCancel: { phase = .idle }
            )
        } else if phase == .finished {
            BrewDoneView(
                beanName: bean.name,
                stepCount: steps.count,
                recipeTotal: steps.reduce(0) { $0 + $1.grams }
            )
            .onTouchDown(label: "Your Coffee is done! Enjoy!") {
                phase = .idle
            }
        }
    }

    /// 0 = not started, 1 = running, 2 = done.
    private func state(for index: Int) -> Int {
        switch phase {
        case .idle:
            return 0
        case .prompt(let current):
            return index < current ? 2 : 0
        case .running(let current, _):
            return index < current ? 2 : (index == current ? 1 : 0)
        case .finished:
            return 2
        }
    }

    private func secondsShown(for index: Int, step: PourStep) -> Int {
        if case .running(let current, _) = phase, current == index {
            return remaining
        }
        return step.seconds
    }

    private func startStep(_ index: Int) {
        guard steps.indices.contains(index) else { return }
        BrewFeedback.stepStarted()
        let seconds = steps[index].seconds
        remaining = seconds
        phase = .running(index, end: Date().addingTimeInterval(TimeInterval(seconds)))
    }

    private func finishStep(_ index: Int) {
        BrewFeedback.stepEnded()
        let next = index + 1
        if steps.indices.contains(next) {
            phase = .prompt(next)
        } else {
            phase = .finished
            model.finishedBrew()
        }
        BrewFeedback.prepare()
    }
}

//
//  RecipeView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/21/25.
//

import SwiftUI
import SwiftData
import UIKit

struct RecipeView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    let bean: Bean
    let mode: BrewMode

    @Query private var grinders: [Grinder]
    @Query private var tools: [Tool]

    @State private var editor: EditTarget<Recipe>?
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

    init(bean: Bean, mode: BrewMode) {
        self.bean = bean
        self.mode = mode
        let raw = mode.rawValue
        _grinders = Query(filter: #Predicate<Grinder> { $0.modeRaw == raw }, sort: \Grinder.name)
        _tools = Query(filter: #Predicate<Tool> { $0.modeRaw == raw }, sort: \Tool.name)
    }

    private var grinder: Grinder? { model.current(.grinder, in: grinders) }
    private var tool: Tool? { model.current(.tool, in: tools) }
    private var recipe: Recipe? { bean.recipe(grinder: grinder, tool: tool) }
    private var steps: [PourStep] { mode == .drip ? (recipe?.sortedPours ?? []) : [] }

    var body: some View {
        // The bean can be deleted while this is open, by an import or a sync merge.
        if bean.isAlive {
            content
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }

    private var content: some View {
        ZStack {
            VStack {
                SheetHeader(title: bean.name)

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack {
                                Image("Powder-icon")
                                    .padding(.trailing, 5)
                                Text(grinder?.name ?? "Grinder")
                                    .font(.smallHeading)
                                    .foregroundStyle(.primary)
                                Spacer()
                            }
                            .padding(.bottom, 14)

                            HStack {
                                Image("Waterdrop-icon")
                                    .padding(.leading, 3)
                                    .padding(.trailing, 7)
                                Text(tool?.name ?? "Tool")
                                    .font(.smallHeading)
                                    .foregroundStyle(.primary)
                                Spacer()
                            }
                        }

                        Spacer()

                        if let recipe {
                            Button("Edit") {
                                editor = EditTarget(item: recipe)
                            }
                            .buttonStyle(.bordered)
                            .buttonBorderShape(.roundedRectangle(radius: 20))
                            .disabled(phase != .idle)
                        }
                    }
                    .padding(.bottom, 25)

                    if let recipe {
                        recipeDetails(recipe)
                    }
                    else {
                        // No matching recipe
                        VStack(alignment: .center) {
                            Spacer()
                            HStack {
                                Spacer()
                                Button("Tap to add recipe") {
                                    editor = EditTarget(item: nil)
                                }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.roundedRectangle(radius: 20))
                                .foregroundStyle(.primary)
                                .disabled(grinder == nil || tool == nil)
                                Spacer()
                            }
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 30)
            }

            timerOverlay
        }
        .sheet(item: $editor) { target in
            if let grinder, let tool {
                EditRecipeView(bean: bean, mode: mode, grinder: grinder, tool: tool, recipe: target.item)
                    .presentationDetents(mode == .espresso ? [.fraction(0.75), .large] : [.large])
                    .saveErrorAlert()
            }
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

    // MARK: - Recipe details

    @ViewBuilder
    private func recipeDetails(_ recipe: Recipe) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    infoBlock("Beans", "\(NumberText.format(recipe.dose))g", bottomPadding: 0)

                    Spacer()

                    if mode == .drip && !steps.isEmpty {
                        Button("Start") {
                            phase = .prompt(0)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.roundedRectangle(radius: 20))
                        .tint(.green)
                        .disabled(phase != .idle)
                    }
                }
                .padding(.bottom, 35)

                HStack {
                    Text("Grind Level")
                        .font(.bigHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 10)

                    Spacer()

                    if phase != .idle {
                        Button("Cancel") {
                            phase = .idle
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.roundedRectangle(radius: 20))
                        .tint(.red)
                    }
                }

                Text("\(recipe.grindLow) - \(recipe.grindHigh)")
                    .font(.infoText)
                    .foregroundStyle(.primary)
                    .padding(.bottom, 35)

                if mode == .espresso {
                    if let yieldGrams = recipe.yieldGrams {
                        infoBlock("Extraction", "\(NumberText.format(yieldGrams))g")
                    }
                    if let seconds = recipe.targetShotSeconds {
                        infoBlock("Shot Time", "\(seconds)s")
                    }
                } else if let celsius = recipe.waterTemperatureCelsius {
                    infoBlock("Water", TemperatureText.format(celsius: celsius))
                }

                if let ratio = recipe.ratio(for: mode) {
                    infoBlock("Ratio", NumberText.ratio(ratio))
                }

                ForEach(Array(steps.enumerated()), id: \.element.uuid) { index, step in
                    DripRecipeDetail(
                        title: step.title,
                        grams: step.grams,
                        total: steps.prefix(index + 1).reduce(0) { $0 + $1.grams },
                        seconds: secondsShown(for: index, step: step),
                        state: state(for: index)
                    )
                }

                if !recipe.notes.isEmpty {
                    Text("Notes")
                        .font(.bigHeading)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 10)

                    Text(recipe.notes)
                        .font(.mainText)
                        .foregroundStyle(.primary)
                        .padding(.bottom, 35)
                }
            }
        }
    }

    private func infoBlock(_ title: String, _ value: String, bottomPadding: CGFloat = 35) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.bigHeading)
                .foregroundStyle(.primary)
                .padding(.bottom, 10)

            Text(value)
                .font(.infoText)
                .foregroundStyle(.primary)
        }
        .padding(.bottom, bottomPadding)
    }

    // MARK: - Timer

    @ViewBuilder
    private var timerOverlay: some View {
        switch phase {
        case .prompt(let index) where steps.indices.contains(index):
            let step = steps[index]
            Button {
                startStep(index)
            } label: {
                TimerButtonView(mode: step.promptName, amount: NumberText.format(step.grams), time: "\(step.seconds)")
            }

        case .finished:
            Button {
                phase = .idle
            } label: {
                HStack {
                    Spacer()
                    VStack(alignment: .center) {
                        Spacer()
                        Text("Your Coffee is done! Enjoy!")
                            .font(.screenHeading)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 20)
                        Spacer()
                    }
                    Spacer()
                }
                .background(
                    Color.black
                        .opacity(0.65)
                        .ignoresSafeArea()
                )
            }

        default:
            EmptyView()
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
        phase = steps.indices.contains(next) ? .prompt(next) : .finished
    }
}

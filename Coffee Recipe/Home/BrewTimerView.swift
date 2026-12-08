//
//  BrewTimerView.swift
//  Coffee Recipe
//
//  The full-screen drip timer. A ring shows the water in the cup: solid green is
//  what's been poured, pale green is what the next pour adds.
//

import SwiftUI

/// The screen before the bloom (waiting for a tap) and while each step runs.
/// It's one view for all of them, so the ring flows from one pour into the next.
struct BrewTimerView: View {
    /// "Bloom", "First pour", …
    let stepName: String
    let stepNumber: Int
    let stepCount: Int
    /// Grams in the cup before this pour.
    let before: Double
    /// What this pour adds.
    let grams: Double
    let seconds: Int
    /// All the recipe's water.
    let recipeTotal: Double
    /// Seconds left while pouring; nil while waiting for the tap.
    let remaining: Int?
    /// For VoiceOver and the UI tests, e.g. "Tap the screen to start your bloom".
    let startLabel: String
    let onStart: () -> Void
    let onCancel: () -> Void

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var isPouring: Bool { remaining != nil }
    private var after: Double { before + grams }

    /// How much the ring shows as poured. While pouring it runs one second ahead,
    /// so each one-second animation lands on the line exactly as time runs out.
    private var poured: Double {
        BrewPhase.pouredAmount(before: before, grams: grams, seconds: seconds, remaining: remaining)
    }

    var body: some View {
        ZStack {
            // Covers the recipe, and swallows taps while pouring.
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            if !isPouring {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTouchDown(label: startLabel, perform: onStart)
                    .accessibilityValue("Pour to \(NumberText.format(after)) grams, adding \(NumberText.format(grams)) grams, \(seconds) seconds")
            }

            content
                // While waiting, every touch goes to the tap layer underneath.
                .allowsHitTesting(isPouring)
                .accessibilityHidden(!isPouring)
        }
    }

    private var content: some View {
        Group {
            if verticalSizeClass == .compact {
                // A phone on its side is too short for one column: ring left, the rest right.
                HStack(spacing: 40) {
                    ring
                    VStack(spacing: 0) {
                        Spacer(minLength: 8)
                        header
                        pourDetail
                            .padding(.top, 16)
                        Spacer(minLength: 8)
                        bottom
                    }
                    .frame(maxWidth: 320)
                }
                .padding(.vertical, 12)
            } else {
                VStack(spacing: 0) {
                    Spacer(minLength: 16)
                    header
                    ring
                        .padding(.top, 28)
                    pourDetail
                        .padding(.top, 24)
                    Spacer(minLength: 16)
                    bottom
                        .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(stepName)
                .font(.title3.weight(.semibold))
            Text("Step \(stepNumber) of \(stepCount)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var ring: some View {
        PourRing(
            filled: poured / max(recipeTotal, 1),
            target: after / max(recipeTotal, 1),
            fillAnimation: isPouring ? .linear(duration: 1) : .easeOut(duration: 0.4)
        ) {
            // The target stays in the middle while pouring, so a pour started late
            // still shows where to stop. The time left is in the pill below.
            Text("\(NumberText.format(after))g")
                .font(.system(size: 52, weight: .semibold))
                .monospacedDigit()
            Text("pour to")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .ringSize()
    }

    private var pourDetail: some View {
        VStack(spacing: 14) {
            HStack(spacing: 6) {
                Text("+\(NumberText.format(grams))g")
                    .foregroundStyle(Color.brewGreen)
                if !isPouring {
                    Text("·")
                        .foregroundStyle(.secondary)
                    Text("\(seconds)s")
                }
            }
            .font(.title3.weight(.semibold))

            // Always laid out, so the ring doesn't move when a pour starts.
            clockPill
                .opacity(isPouring ? 1 : 0)
                .accessibilityHidden(!isPouring)
        }
    }

    /// The time left in the step, e.g. "0:08".
    private var clockPill: some View {
        Label(Self.clock(remaining ?? seconds), systemImage: "clock")
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(.tertiarySystemFill), in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(remaining ?? seconds) seconds left")
    }

    private var bottom: some View {
        Group {
            if isPouring {
                Button("Cancel", role: .destructive, action: onCancel)
                    .accessibilityIdentifier("brew-cancel") // Tests: the recipe card under the timer has a Cancel button too.
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .tint(.red)
            } else {
                TapCue(text: "Tap anywhere to start")
            }
        }
        // The same height either way, so the ring doesn't jump when a pour starts.
        .frame(height: 110, alignment: .bottom)
    }

    /// 74 → "1:14".
    static func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// After the last pour: a full ring.
struct BrewDoneView: View {
    let beanName: String
    let stepCount: Int
    let recipeTotal: Double

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        Group {
            if verticalSizeClass == .compact {
                // Same arrangement as the pour screens on a phone on its side.
                HStack(spacing: 40) {
                    ring
                    VStack(spacing: 0) {
                        Spacer(minLength: 8)
                        header
                        message
                            .padding(.top, 16)
                        Spacer(minLength: 8)
                        closeHint
                    }
                    .frame(maxWidth: 320)
                }
                .padding(.vertical, 12)
            } else {
                VStack(spacing: 0) {
                    Spacer(minLength: 16)
                    header
                    ring
                        .padding(.top, 28)
                    message
                        .padding(.top, 24)
                    Spacer(minLength: 16)
                    closeHint
                        .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(beanName)
                .font(.title3.weight(.semibold))
            Text(stepCount == 1 ? "1 step" : "All \(stepCount) steps")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var ring: some View {
        PourRing(filled: 1, target: 1, fillAnimation: .default) {
            Image(systemName: "checkmark")
                .font(.system(size: 64, weight: .bold))
                .foregroundStyle(.green)
        }
        .ringSize()
    }

    private var message: some View {
        VStack(spacing: 4) {
            Text("Your coffee is done")
                .font(.title2.weight(.bold))
            Text("\(NumberText.format(recipeTotal))g · Enjoy!")
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }

    private var closeHint: some View {
        Text("Tap anywhere to close")
            .font(.headline)
            .foregroundStyle(.secondary)
            // Same height as the pour screens' bottom, so the ring stays put.
            .frame(height: 110, alignment: .bottom)
    }
}

private extension View {
    /// Up to 250 points, smaller when the screen is short. Gets its space before the
    /// spacers around it, which would otherwise take an equal share.
    func ringSize() -> some View {
        aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 250, maxHeight: 250)
            .layoutPriority(1)
    }
}

/// The ring: a gray track, a pale band up to `target`, and solid green up to `filled`.
/// Both are fractions of the recipe's water, from 0 to 1.
struct PourRing<Center: View>: View {
    var filled: Double
    var target: Double
    var fillAnimation: Animation
    var lineWidth: CGFloat = 22
    @ViewBuilder var center: Center

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemGray5), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(target, 0), 1))
                .stroke(Color.green.opacity(0.3), lineWidth: lineWidth)
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: target)
            Circle()
                .trim(from: 0, to: min(max(filled, 0), 1))
                .stroke(Color.green, lineWidth: lineWidth)
                .rotationEffect(.degrees(-90))
                .animation(fillAnimation, value: filled)
            VStack(spacing: 2) {
                center
            }
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .padding(lineWidth)
        }
        .padding(lineWidth / 2)
    }
}

/// A finger tapping, with two ripples at its tip. The ripples spread once when it appears;
/// nothing keeps moving, so the UI tests can tell when the app is idle.
private struct TapCue: View {
    let text: String
    @State private var rippled = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color.green.opacity(0.35), lineWidth: 2)
                    .frame(width: 56, height: 56)
                Circle()
                    .stroke(Color.green.opacity(0.7), lineWidth: 2)
                    .frame(width: 30, height: 30)
            }
            .scaleEffect(rippled ? 1 : 0.4)
            .opacity(rippled ? 1 : 0)
            // Centered on the fingertip.
            .offset(x: -4, y: 4)
            .overlay(alignment: .bottom) {
                Image(systemName: "hand.point.up.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.brewGreen)
                    .offset(y: 22)
            }
            .padding(.bottom, 22)

            Text(text)
                .font(.headline)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                rippled = true
            }
        }
    }
}

private extension Color {
    /// A green dark enough to read as text on light backgrounds.
    static let brewGreen = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? .systemGreen
            : UIColor(red: 0.14, green: 0.54, blue: 0.24, alpha: 1)
    })
}

//
//  SpeedTest.swift
//  Coffee Recipe
//
//  Debug builds only. Launch with the "-speedTest" argument to fill a separate local
//  store with about 10 times a heavy user's data and print timings to the console.
//

#if DEBUG
import Foundation
import SwiftData
import os

@MainActor
enum SpeedLog {
    /// Read with: xcrun simctl spawn booted log show --predicate 'category == "SpeedTest"'
    private static let logger = Logger(subsystem: "com.johkeonsang.Coffee-Recipe", category: "SpeedTest")

    static var isEnabled: Bool { Persistence.isSpeedTest }
    private static var starts: [String: CFAbsoluteTime] = [:]

    static func start(_ name: String) {
        guard isEnabled else { return }
        starts[name] = CFAbsoluteTimeGetCurrent()
    }

    static func end(_ name: String) {
        guard isEnabled, let start = starts.removeValue(forKey: name) else { return }
        report(name, milliseconds: (CFAbsoluteTimeGetCurrent() - start) * 1000)
    }

    static func report(_ name: String, milliseconds: Double) {
        guard isEnabled else { return }
        let message = "[SpeedTest] \(name): \(Int(milliseconds.rounded())) ms"
        print(message)
        logger.notice("\(message, privacy: .public)")
    }

    /// Time since the process started, for the launch measurement.
    static func millisecondsSinceProcessStart() -> Double? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0 else { return nil }
        let started = info.kp_proc.p_starttime
        let startSeconds = Double(started.tv_sec) + Double(started.tv_usec) / 1_000_000
        return (Date().timeIntervalSince1970 - startSeconds) * 1000
    }

    private static var reportedLaunch = false

    static func reportLaunchOnce() {
        guard isEnabled, !reportedLaunch, let ms = millisecondsSinceProcessStart() else { return }
        reportedLaunch = true
        report("App launch to Home screen", milliseconds: ms)
    }
}

@MainActor
enum SpeedTestData {

    /// 100 roasteries, 500 beans, 2,000 recipes, and 10,000 pour steps, split across both modes.
    static func seedIfEmpty(_ model: CoffeeModel) {
        guard model.isEmpty else { return }
        let context = model.context
        let start = CFAbsoluteTimeGetCurrent()

        for mode in BrewMode.allCases {
            let grinders = (1...2).map { Grinder(name: "\(mode.title) Grinder \($0)", mode: mode) }
            let tools = (1...2).map { Tool(name: mode == .espresso ? "Espresso Machine \($0)" : "Dripper \($0)", mode: mode) }
            grinders.forEach { context.insert($0) }
            tools.forEach { context.insert($0) }

            for roasteryNumber in 1...50 {
                let roastery = Roastery(name: String(format: "%@ Roastery %02d", mode.title, roasteryNumber), mode: mode)
                context.insert(roastery)
                for beanNumber in 1...5 {
                    let bean = Bean(
                        name: "Bean \(beanNumber)",
                        colorName: BeanColors.all[(roasteryNumber + beanNumber) % BeanColors.all.count],
                        roastDate: Calendar.current.date(byAdding: .day, value: -beanNumber * 3, to: Date())
                    )
                    context.insert(bean)
                    bean.roastery = roastery
                    for grinder in grinders {
                        for tool in tools {
                            let recipe = Recipe()
                            context.insert(recipe)
                            recipe.dose = mode == .espresso ? 18 : 15
                            recipe.grindLow = "11"
                            recipe.grindHigh = "11"
                            recipe.yieldGrams = mode == .espresso ? 36 : nil
                            recipe.targetShotSeconds = mode == .espresso ? 28 : nil
                            recipe.waterTemperatureCelsius = mode == .drip ? 93 : nil
                            recipe.notes = "Speed test recipe"
                            recipe.bean = bean
                            recipe.grinder = grinder
                            recipe.tool = tool
                            for position in 0..<5 {
                                let step = PourStep(position: position, grams: position == 0 ? 45 : 50, seconds: position == 0 ? 30 : 20)
                                context.insert(step)
                                step.recipe = recipe
                            }
                        }
                    }
                }
            }
            model.select(.grinder, grinders[0].uuid, mode: mode)
            model.select(.tool, tools[0].uuid, mode: mode)
        }

        do {
            try context.save()
            report("Create test data", start: start)
        } catch {
            print("[SpeedTest] Creating test data failed: \(error.localizedDescription)")
        }
    }

    private static func report(_ name: String, start: CFAbsoluteTime) {
        SpeedLog.report(name, milliseconds: (CFAbsoluteTimeGetCurrent() - start) * 1000)
    }

    /// With "-speedTestBackup", exports all data and imports it again, timing each part.
    static func runBackupRoundTripIfRequested(_ model: CoffeeModel) {
        guard ProcessInfo.processInfo.arguments.contains("-speedTestBackup") else { return }
        guard let url = model.makeBackupFile() else { return }
        do {
            let start = CFAbsoluteTimeGetCurrent()
            let backup = try model.readBackup(at: url)
            report("Read and check the backup file", start: start)
            model.restore(backup)
        } catch {
            print("[SpeedTest] Backup round trip failed: \(error.localizedDescription)")
        }
    }
}
#endif

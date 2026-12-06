//
//  Persistence.swift
//  Coffee Recipe
//

import Foundation
import SwiftData

/// Opens the database when the app starts.
@MainActor
enum Persistence {

    enum Launch {
        case ready(ModelContainer, CoffeeModel)
        case failed(String)
    }

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    #if DEBUG
    /// The speed test uses its own local store with sync off, so test data is never uploaded.
    static var isSpeedTest: Bool {
        ProcessInfo.processInfo.arguments.contains("-speedTest")
    }

    /// UI tests use their own local store with sync off. "-uiTestingReset" starts it empty.
    static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-uiTesting")
    }

    private static func uiTestStore() -> URL {
        let url = URL.applicationSupportDirectory.appending(path: "UITest.store")
        if ProcessInfo.processInfo.arguments.contains("-uiTestingReset") {
            let path = url.path(percentEncoded: false)
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(atPath: path + suffix)
            }
            if let defaults = UserDefaults(suiteName: "UITest") {
                for key in defaults.dictionaryRepresentation().keys {
                    defaults.removeObject(forKey: key)
                }
            }
            // Saved with the app's own settings, so a test's unit doesn't carry into the next.
            UserDefaults.standard.removeObject(forKey: TemperatureText.unitKey)
        }
        return url
    }
    #endif

    static func launch() -> Launch {
        do {
            let schema = Schema(CoffeeSchema.models)
            let configuration: ModelConfiguration
            var cloudSyncEnabled = true

            if isRunningTests {
                configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                cloudSyncEnabled = false
            } else {
                #if DEBUG
                if isSpeedTest {
                    let url = URL.applicationSupportDirectory.appending(path: "SpeedTest.store")
                    configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
                    cloudSyncEnabled = false
                } else if isUITesting {
                    configuration = ModelConfiguration(schema: schema, url: uiTestStore(), cloudKitDatabase: .none)
                    cloudSyncEnabled = false
                } else if MockData.isEnabled {
                    // Sample data stays on this device, in its own store.
                    configuration = ModelConfiguration(schema: schema, url: MockData.storeURL(), cloudKitDatabase: .none)
                    cloudSyncEnabled = false
                } else {
                    configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
                }
                #else
                configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
                #endif
            }

            // If the store can't be opened this throws, and the file is left untouched.
            let container = try ModelContainer(for: schema, configurations: configuration)

            #if DEBUG
            let defaults: UserDefaults
            if isSpeedTest {
                defaults = UserDefaults(suiteName: "SpeedTest") ?? .standard
            } else if isUITesting {
                defaults = UserDefaults(suiteName: "UITest") ?? .standard
            } else if MockData.isEnabled {
                defaults = UserDefaults(suiteName: "MockData") ?? .standard
            } else {
                defaults = .standard
            }
            let model = CoffeeModel(context: container.mainContext, cloudSyncEnabled: cloudSyncEnabled, defaults: defaults)
            if isSpeedTest {
                SpeedTestData.seedIfEmpty(model)
            } else if MockData.isEnabled && !isUITesting {
                MockData.seedIfEmpty(model)
            }
            #else
            let model = CoffeeModel(context: container.mainContext, cloudSyncEnabled: cloudSyncEnabled)
            #endif

            return .ready(container, model)
        } catch {
            return .failed(error.localizedDescription)
        }
    }
}

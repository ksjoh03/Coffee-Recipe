//
//  ScreenView.swift
//  Coffee Recipe
//
//  Created by Keonsang Joh on 8/19/25.
//

import SwiftUI
import CloudKit
import CoreData

/// The root view. It keeps sync status current and merges duplicates that sync can create.
struct ScreenView: View {

    @Environment(CoffeeModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        MainView()
            .task {
                model.mergeDuplicates()
                await model.refreshSyncStatus()
                #if DEBUG
                try? await Task.sleep(for: .seconds(1))
                SpeedTestData.runBackupRoundTripIfRequested(model)
                #endif
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    model.mergeDuplicates()
                    Task { await model.refreshSyncStatus() }
                }
            }
            // Changes arrived from iCloud.
            .onReceive(
                NotificationCenter.default
                    .publisher(for: .NSPersistentStoreRemoteChange)
                    .debounce(for: .seconds(1), scheduler: RunLoop.main)
            ) { _ in
                model.mergeDuplicates()
                model.checkSyncedRecipes()
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: .CKAccountChanged)
                    .receive(on: RunLoop.main)
            ) { _ in
                Task { await model.refreshSyncStatus() }
            }
            .onReceive(
                NotificationCenter.default
                    .publisher(for: NSPersistentCloudKitContainer.eventChangedNotification)
                    .receive(on: RunLoop.main)
            ) { notification in
                model.handleCloudEvent(notification)
            }
    }
}

#if DEBUG
#Preview {
    ScreenView()
        .previewEnvironment()
}
#endif

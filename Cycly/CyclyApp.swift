//
//  CyclyApp.swift
//  Cycly
//
//  Created by Yamaguchi Ryo on 2025/10/27.
//

import SwiftUI
import SwiftData

@main
struct CyclyApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Task.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
            // 注意: CloudKit同期は後のステップでXcodeのCapabilitiesから設定します
            // cloudKitDatabase: .automatic
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}

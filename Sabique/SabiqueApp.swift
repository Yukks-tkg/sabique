//
//  SabiqueApp.swift
//  Sabique
//
//  Created by 高木祐輝 on 2026/01/14.
//

import SwiftUI
import SwiftData
import StoreKit
import Combine
import FirebaseCore
import FirebaseAuth

@main
struct SabiqueApp: App {
    @StateObject private var playerManager = ChorusPlayerManager()
    @StateObject private var storeManager = StoreManager()
    @StateObject private var authManager = AuthManager()
    @StateObject private var communityManager = CommunityManager()

    let modelContainer: ModelContainer

    init() {
        FirebaseApp.configure()

        do {
            let schema = Schema(SchemaV1.models)
            let config = ModelConfiguration()
            self.modelContainer = try ModelContainer(
                for: schema,
                migrationPlan: SabiqueMigrationPlan.self,
                configurations: config
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    @ViewBuilder
    private var rootView: some View {
#if DEBUG && targetEnvironment(simulator)
        if ShuffleSimulatorFixture.enabled {
            NavigationStack {
                PlaylistDetailView(playlist: ShuffleSimulatorFixture.playlist)
            }
        } else if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
            Color.clear
        } else {
            MainTabView()
        }
#else
        MainTabView()
#endif
    }

    var body: some Scene {
        WindowGroup {
            rootView
                .modifier(MedleyReviewPrompt())
                .environmentObject(playerManager)
                .environmentObject(storeManager)
                .environmentObject(authManager)
                .environmentObject(communityManager)
                .onAppear {
                    // サインイン済みならプロフィールデータを事前取得
                    if let userId = authManager.currentUser?.uid {
                        Task {
                            await communityManager.prefetchUserProfile(userId: userId)
                        }
                    }
                }
        }
        .modelContainer(modelContainer)
    }
}

private struct MedleyReviewPrompt: ViewModifier {
    @EnvironmentObject private var playerManager: ChorusPlayerManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview

    func body(content: Content) -> some View {
        // @Published emits its current value on subscription. Only count new completions.
        content.onReceive(playerManager.$completedMedleys.dropFirst()) { _ in
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            if MedleyReviewPolicy.recordCompletion(isActive: scenePhase == .active, version: version) {
                requestReview()
            }
        }
    }
}

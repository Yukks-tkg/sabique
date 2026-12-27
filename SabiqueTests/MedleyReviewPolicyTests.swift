import Foundation
import Testing
@testable import Sabique

@MainActor
struct MedleyReviewPolicyTests {
    private let suite = "Sabique.MedleyReviewPolicyTests.\(UUID().uuidString)"

    private func finish(day: Int = 0, active: Bool = true, version: String? = "2.8") -> Bool {
        // Reopen the defaults suite for each completion to verify persistent state.
        MedleyReviewPolicy.recordCompletion(
            isActive: active,
            version: version,
            now: Date(timeIntervalSince1970: TimeInterval(day * 86_400)),
            defaults: UserDefaults(suiteName: suite)!
        )
    }

    private func cleanUp() {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    @Test func fifthCompletionRequestsOnlyOncePerVersion() {
        defer { cleanUp() }
        for _ in 1...4 { #expect(!finish()) }
        #expect(finish())
        for _ in 1...10 { #expect(!finish(day: 400)) }
    }

    @Test func backgroundFinishesCountWithoutTriggeringThePrompt() {
        defer { cleanUp() }
        for _ in 1...8 { #expect(!finish(active: false)) }
        #expect(!finish(version: nil))
        #expect(finish())
    }

    @Test func eachNewVersionNeedsFiveAdditionalFinishes() {
        defer { cleanUp() }
        for _ in 1...5 { _ = finish() }
        for _ in 1...4 { #expect(!finish(day: 183, version: "2.9")) }
        #expect(finish(day: 183, version: "2.9"))
    }

    @Test func frequentUpdatesCannotBypassTheCooldown() {
        defer { cleanUp() }
        for _ in 1...5 { _ = finish() }
        for _ in 1...8 { #expect(!finish(day: 182, version: "2.9")) }
        #expect(finish(day: 183, version: "2.9"))
        for _ in 1...8 { #expect(!finish(day: 365, version: "3.0")) }
        #expect(finish(day: 366, version: "3.0"))
    }
}

import Foundation

@MainActor
enum MedleyReviewPolicy {
    private static let countKey = "medleyReview.completionsSinceRequest"
    private static let dateKey = "medleyReview.lastRequestDate"
    private static let versionKey = "medleyReview.lastRequestedVersion"
    private static let threshold = 5
    // At most two attempts in any 365-day period, even across app updates.
    private static let cooldown: TimeInterval = 183 * 24 * 60 * 60

    static func recordCompletion(
        isActive: Bool,
        version: String?,
        now: Date = .now,
        defaults: UserDefaults = .standard
    ) -> Bool {
        let count = defaults.integer(forKey: countKey)
        if count < threshold {
            defaults.set(count + 1, forKey: countKey)
        }
        // Background listening counts, but a request must coincide with a foreground finish.
        guard count + 1 >= threshold, isActive,
              let version, !version.isEmpty,
              defaults.string(forKey: versionKey) != version else { return false }
        if let last = defaults.object(forKey: dateKey) as? Date,
           now.timeIntervalSince(last) < cooldown {
            return false
        }

        // StoreKit doesn't report whether it actually displayed the prompt.
        defaults.set(0, forKey: countKey)
        defaults.set(now, forKey: dateKey)
        defaults.set(version, forKey: versionKey)
        return true
    }
}

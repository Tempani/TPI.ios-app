import Foundation

/// Build-time API environments. Switch via Xcode scheme / Info.plist — never hard-code
/// production hosts throughout the app.
enum AppEnvironment: String, CaseIterable, Sendable {
    case development
    case staging
    case production

    static var current: AppEnvironment {
        let raw = Bundle.main.object(forInfoDictionaryKey: "TEMPANI_API_ENVIRONMENT") as? String
            ?? ProcessInfo.processInfo.environment["TEMPANI_API_ENVIRONMENT"]
            ?? "development"
        return AppEnvironment(rawValue: raw.lowercased()) ?? .development
    }

    /// Medusa Store API base URL (no trailing slash).
    var apiBaseURL: URL {
        if let override = Bundle.main.object(forInfoDictionaryKey: "TEMPANI_API_BASE_URL") as? String,
           !override.isEmpty,
           let url = URL(string: override) {
            return url
        }
        switch self {
        case .development:
            // Simulator → host machine. Device builds should set TEMPANI_API_BASE_URL.
            return URL(string: "http://127.0.0.1:9000")!
        case .staging:
            return URL(string: "https://api-staging.tempani.com")!
        case .production:
            return URL(string: "https://api.tempani.com")!
        }
    }

    /// Publishable API key (`pk_…`) — public client credential, same as WebFront.
    /// Never place Turso, Mollie private keys, or Medusa JWT/admin secrets here.
    var publishableAPIKey: String {
        if let key = Bundle.main.object(forInfoDictionaryKey: "TEMPANI_PUBLISHABLE_API_KEY") as? String,
           !key.isEmpty,
           !key.hasPrefix("$(") {
            return key
        }
        // Development fallback mirrors WebFront `constants.ts` so local Simulator
        // works against a seeded Medusa instance without extra setup.
        switch self {
        case .development:
            return "pk_3c4605ca67d56fcfb9963b191a75306c4f20141d0047added31ded56300ad1d5"
        case .staging, .production:
            return ""
        }
    }

    var displayName: String {
        switch self {
        case .development: return "Development"
        case .staging: return "Staging"
        case .production: return "Production"
        }
    }
}

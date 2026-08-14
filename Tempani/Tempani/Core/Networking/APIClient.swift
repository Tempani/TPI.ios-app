import Foundation

/// Shared URLSession client for the Tempani Medusa Store / Auth APIs.
actor APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    private var authToken: String?
    private let environment: AppEnvironment
    private let publishableKey: String
    private let baseURL: URL

    init(
        environment: AppEnvironment = .current,
        session: URLSession = .shared
    ) {
        self.environment = environment
        self.baseURL = environment.apiBaseURL
        self.publishableKey = environment.publishableAPIKey
        self.session = session
        self.authToken = KeychainStore.shared.string(for: .authToken)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            if let date = ISO8601DateFormatter.fractional.date(from: value)
                ?? ISO8601DateFormatter.standard.date(from: value) {
                return date
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid date: \(value)"
            )
        }
        self.decoder = decoder

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder
    }

    func setAuthToken(_ token: String?) {
        authToken = token
        KeychainStore.shared.set(token, for: .authToken)
    }

    func currentAuthToken() -> String? { authToken }

    func request<T: Decodable>(
        method: String,
        path: String,
        query: [String: String?] = [:],
        body: (any Encodable)? = nil,
        authenticated: Bool = false
    ) async throws -> T {
        let data = try await perform(
            method: method,
            path: path,
            query: query,
            body: body,
            authenticated: authenticated
        )
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(String(describing: error))
        }
    }

    func requestData(
        method: String,
        path: String,
        query: [String: String?] = [:],
        body: (any Encodable)? = nil,
        authenticated: Bool = false
    ) async throws -> Data {
        try await perform(
            method: method,
            path: path,
            query: query,
            body: body,
            authenticated: authenticated
        )
    }

    private func perform(
        method: String,
        path: String,
        query: [String: String?],
        body: (any Encodable)?,
        authenticated: Bool
    ) async throws -> Data {
        if publishableKey.isEmpty, path.hasPrefix("/store") {
            throw APIError.invalidConfiguration(
                "Missing publishable API key. Set TEMPANI_PUBLISHABLE_API_KEY in the build configuration."
            )
        }

        let url = try buildURL(path: path, query: query)
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if path.hasPrefix("/store") || path.hasPrefix("/auth") {
            // Auth routes may not always require publishable key, but storefront sends it for store.
            if path.hasPrefix("/store") {
                request.setValue(publishableKey, forHTTPHeaderField: "x-publishable-api-key")
            }
        }
        if authenticated {
            guard let token = authToken, !token.isEmpty else {
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        } else if let token = authToken, !token.isEmpty {
            // Attach JWT when available (cart association, etc.) without requiring auth.
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body {
            do {
                request.httpBody = try encoder.encode(AnyEncodable(body))
            } catch {
                throw APIError.encoding(String(describing: error))
            }
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.from(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            throw APIError.map(statusCode: http.statusCode, message: Self.extractMessage(from: data))
        }

        return data
    }

    private func buildURL(path: String, query: [String: String?]) throws -> URL {
        let base = baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let trimmed = path.hasPrefix("/") ? path : "/\(path)"
        guard var components = URLComponents(string: base + trimmed) else {
            throw APIError.invalidConfiguration("Invalid URL path: \(path)")
        }
        let items = query.compactMap { key, value -> URLQueryItem? in
            guard let value else { return nil }
            return URLQueryItem(name: key, value: value)
        }
        if !items.isEmpty {
            components.queryItems = items
        }
        guard let url = components.url else {
            throw APIError.invalidConfiguration("Could not resolve URL for \(path)")
        }
        return url
    }

    private static func extractMessage(from data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)
        }
        if let message = obj["message"] as? String { return message }
        if let type = obj["type"] as? String { return type }
        return nil
    }
}

private struct AnyEncodable: Encodable {
    private let encodeFunc: (Encoder) throws -> Void
    init(_ value: any Encodable) {
        encodeFunc = { encoder in try value.encode(to: encoder) }
    }
    func encode(to encoder: Encoder) throws { try encodeFunc(encoder) }
}

extension ISO8601DateFormatter {
    static let standard: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}

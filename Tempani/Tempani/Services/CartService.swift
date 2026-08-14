import Foundation

struct CartService {
    private let client: APIClient
    private let regionService: RegionService

    init(client: APIClient = .shared, regionService: RegionService = RegionService()) {
        self.client = client
        self.regionService = regionService
    }

    func retrieve(cartId: String) async throws -> StoreCart {
        let response: CartResponse = try await client.request(
            method: "GET",
            path: "/store/carts/\(cartId)",
            query: ["fields": AppConfig.cartFields]
        )
        return response.cart
    }

    func create(regionId: String? = nil) async throws -> StoreCart {
        let region_id: String
        if let regionId {
            region_id = regionId
        } else {
            region_id = try await regionService.ensureRegionId()
        }
        let response: CartResponse = try await client.request(
            method: "POST",
            path: "/store/carts",
            query: ["fields": AppConfig.cartFields],
            body: ["region_id": region_id]
        )
        LocalStore.set(response.cart.id, for: .cartId)
        return response.cart
    }

    func ensureCart() async throws -> StoreCart {
        if let id = LocalStore.string(.cartId) {
            do {
                return try await retrieve(cartId: id)
            } catch {
                LocalStore.set(nil, for: .cartId)
            }
        }
        return try await create()
    }

    func addLineItem(variantId: String, quantity: Int = 1) async throws -> StoreCart {
        let cart = try await ensureCart()
        let response: CartResponse = try await client.request(
            method: "POST",
            path: "/store/carts/\(cart.id)/line-items",
            query: ["fields": AppConfig.cartFields],
            body: ["variant_id": variantId, "quantity": quantity]
        )
        LocalStore.set(response.cart.id, for: .cartId)
        return response.cart
    }

    func updateLineItem(lineId: String, quantity: Int) async throws -> StoreCart {
        guard let cartId = LocalStore.string(.cartId) else { throw APIError.emptyCart }
        if quantity <= 0 {
            return try await removeLineItem(lineId: lineId)
        }
        let response: CartResponse = try await client.request(
            method: "POST",
            path: "/store/carts/\(cartId)/line-items/\(lineId)",
            query: ["fields": AppConfig.cartFields],
            body: ["quantity": quantity]
        )
        return response.cart
    }

    func removeLineItem(lineId: String) async throws -> StoreCart {
        guard let cartId = LocalStore.string(.cartId) else { throw APIError.emptyCart }
        _ = try await client.requestData(
            method: "DELETE",
            path: "/store/carts/\(cartId)/line-items/\(lineId)",
            query: ["fields": AppConfig.cartFields]
        )
        return try await retrieve(cartId: cartId)
    }

    func update(_ body: [String: AnyEncodableValue]) async throws -> StoreCart {
        guard let cartId = LocalStore.string(.cartId) else { throw APIError.emptyCart }
        let response: CartResponse = try await client.request(
            method: "POST",
            path: "/store/carts/\(cartId)",
            query: ["fields": AppConfig.cartFields],
            body: body
        )
        return response.cart
    }

    func addShippingMethod(optionId: String) async throws -> StoreCart {
        guard let cartId = LocalStore.string(.cartId) else { throw APIError.emptyCart }
        let response: CartResponse = try await client.request(
            method: "POST",
            path: "/store/carts/\(cartId)/shipping-methods",
            query: ["fields": AppConfig.cartFields],
            body: ["option_id": optionId]
        )
        return response.cart
    }

    func listShippingOptions(cartId: String) async throws -> [StoreShippingOption] {
        let response: ShippingOptionsResponse = try await client.request(
            method: "GET",
            path: "/store/shipping-options",
            query: ["cart_id": cartId]
        )
        return response.shippingOptions
    }

    func complete() async throws -> CompleteCartResponse {
        guard let cartId = LocalStore.string(.cartId) else { throw APIError.emptyCart }
        return try await client.request(
            method: "POST",
            path: "/store/carts/\(cartId)/complete",
            query: ["fields": "*order,*order.items"]
        )
    }

    func clearLocalCart() {
        LocalStore.set(nil, for: .cartId)
    }
}

/// Type-erased JSON-friendly encodable dictionary values.
enum AnyEncodableValue: Encodable, Sendable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case array([AnyEncodableValue])
    case object([String: AnyEncodableValue])
    case null

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let v): try container.encode(v)
        case .int(let v): try container.encode(v)
        case .double(let v): try container.encode(v)
        case .bool(let v): try container.encode(v)
        case .array(let v): try container.encode(v)
        case .object(let v): try container.encode(v)
        case .null: try container.encodeNil()
        }
    }

    static func address(_ address: StoreAddress) -> AnyEncodableValue {
        .object([
            "first_name": .string(address.firstName ?? ""),
            "last_name": .string(address.lastName ?? ""),
            "address_1": .string(address.address1 ?? ""),
            "address_2": .string(address.address2 ?? ""),
            "city": .string(address.city ?? ""),
            "postal_code": .string(address.postalCode ?? ""),
            "country_code": .string(address.countryCode ?? "nl"),
            "phone": .string(address.phone ?? ""),
        ])
    }
}

extension Dictionary where Key == String, Value == AnyEncodableValue {
    func encodeBody() -> [String: AnyEncodableValue] { self }
}

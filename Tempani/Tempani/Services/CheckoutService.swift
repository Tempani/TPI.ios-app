import Foundation

struct CheckoutService {
    private let client: APIClient
    private let cartService: CartService

    init(client: APIClient = .shared, cartService: CartService = CartService()) {
        self.client = client
        self.cartService = cartService
    }

    func listPaymentProviders(regionId: String) async throws -> [StorePaymentProvider] {
        let response: PaymentProvidersResponse = try await client.request(
            method: "GET",
            path: "/store/payment-providers",
            query: ["region_id": regionId]
        )
        var providers = response.paymentProviders
        if !providers.contains(where: { $0.id.contains("system_default") }) {
            providers.append(StorePaymentProvider(id: "pp_system_default"))
        }
        return providers
    }

    /// Mirrors WebFront: create/update payment session via Medusa Store payment collections.
    func initiatePaymentSession(
        cart: StoreCart,
        providerId: String,
        data: [String: AnyEncodableValue]? = nil
    ) async throws -> StorePaymentCollection {
        // Medusa JS SDK `initiatePaymentSession` posts to payment collections.
        // 1) Ensure payment collection exists / create session
        struct SessionBody: Encodable {
            let provider_id: String
            let data: [String: AnyEncodableValue]?
        }

        // Prefer the cart-linked payment collection endpoint used by Medusa v2 storefront SDK.
        if let collectionId = cart.paymentCollection?.id {
            let response: PaymentCollectionResponse = try await client.request(
                method: "POST",
                path: "/store/payment-collections/\(collectionId)/payment-sessions",
                body: SessionBody(provider_id: providerId, data: data)
            )
            return response.paymentCollection
        }

        // Create payment collection for cart then add session
        struct CreateCollectionBody: Encodable {
            let cart_id: String
        }
        let created: PaymentCollectionResponse = try await client.request(
            method: "POST",
            path: "/store/payment-collections",
            body: CreateCollectionBody(cart_id: cart.id)
        )

        let response: PaymentCollectionResponse = try await client.request(
            method: "POST",
            path: "/store/payment-collections/\(created.paymentCollection.id)/payment-sessions",
            body: SessionBody(provider_id: providerId, data: data)
        )
        return response.paymentCollection
    }

    func prepareCheckout(
        email: String,
        address: StoreAddress,
        shippingOptionId: String,
        promoCodes: [String]
    ) async throws -> StoreCart {
        var body: [String: AnyEncodableValue] = [
            "email": .string(email),
            "shipping_address": .address(address),
            "billing_address": .address(address),
        ]
        if !promoCodes.isEmpty {
            body["promo_codes"] = .array(promoCodes.map { .string($0) })
        }
        _ = try await cartService.update(body)
        return try await cartService.addShippingMethod(optionId: shippingOptionId)
    }
}

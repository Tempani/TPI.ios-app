import Foundation

struct OrderService {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    func listOrders(limit: Int = 50) async throws -> [StoreOrder] {
        let response: OrdersResponse = try await client.request(
            method: "GET",
            path: "/store/orders",
            query: [
                "limit": String(limit),
                "fields": AppConfig.orderFields,
            ],
            authenticated: true
        )
        return response.orders
    }

    func retrieve(orderId: String) async throws -> StoreOrder {
        let response: OrderResponse = try await client.request(
            method: "GET",
            path: "/store/orders/\(orderId)",
            query: ["fields": AppConfig.orderFields],
            authenticated: true
        )
        return response.order
    }
}

import Foundation

struct ProductService {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    func listProducts(
        regionId: String?,
        query: String? = nil,
        categoryId: String? = nil,
        collectionId: String? = nil,
        limit: Int = AppConfig.defaultPageSize,
        offset: Int = 0,
        preferCache: Bool = true
    ) async throws -> (products: [StoreProduct], count: Int) {
        let params: [String: String?] = [
            "fields": AppConfig.productFields,
            "limit": String(limit),
            "offset": String(offset),
            "region_id": regionId,
            "q": query,
            "category_id": categoryId,
            "collection_id": collectionId,
        ]

        let cacheKey = "products:" + params
            .map { "\($0.key)=\($0.value ?? "")" }
            .sorted()
            .joined(separator: "&")

        if preferCache, let cached: ProductsResponse = await CatalogueCache.shared.get(cacheKey) {
            let published = cached.products.filter(\.isPublished)
            return (published, cached.count ?? published.count)
        }

        let response: ProductsResponse = try await client.request(
            method: "GET",
            path: "/store/products",
            query: params
        )
        await CatalogueCache.shared.set(response, for: cacheKey)
        let published = response.products.filter(\.isPublished)
        return (published, response.count ?? published.count)
    }

    func retrieveProduct(id: String, regionId: String?) async throws -> StoreProduct {
        // Always fetch fresh detail so price/inventory stay current.
        let response: ProductResponse = try await client.request(
            method: "GET",
            path: "/store/products/\(id)",
            query: [
                "fields": AppConfig.productFields,
                "region_id": regionId,
            ]
        )
        return response.product
    }

    func retrieveByHandle(_ handle: String, regionId: String?) async throws -> StoreProduct? {
        let response: ProductsResponse = try await client.request(
            method: "GET",
            path: "/store/products",
            query: [
                "handle": handle,
                "fields": AppConfig.productFields,
                "region_id": regionId,
                "limit": "1",
            ]
        )
        return response.products.first
    }

    func listCategories(preferCache: Bool = true) async throws -> [StoreCategory] {
        let key = "categories"
        if preferCache, let cached: CategoriesResponse = await CatalogueCache.shared.get(key) {
            return cached.productCategories
        }
        let response: CategoriesResponse = try await client.request(
            method: "GET",
            path: "/store/product-categories",
            query: ["limit": "50"]
        )
        await CatalogueCache.shared.set(response, for: key)
        return response.productCategories
    }

    func listCollections(preferCache: Bool = true) async throws -> [StoreCollection] {
        let key = "collections"
        if preferCache, let cached: CollectionsResponse = await CatalogueCache.shared.get(key) {
            return cached.collections
        }
        let response: CollectionsResponse = try await client.request(
            method: "GET",
            path: "/store/collections",
            query: ["limit": "50"]
        )
        await CatalogueCache.shared.set(response, for: key)
        return response.collections
    }

    func invalidateCatalogueCache() async {
        await CatalogueCache.shared.removeAll()
    }
}

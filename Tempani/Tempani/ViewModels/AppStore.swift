import Foundation
import Observation

@MainActor
@Observable
final class AppStore {
    var customer: StoreCustomer?
    var cart: StoreCart?
    var regionId: String?
    var currencyCode: String = "eur"
    var categories: [StoreCategory] = []
    var collections: [StoreCollection] = []
    var wishlistIds: Set<String> = []
    var isBootstrapping = true
    var bootstrapError: String?
    var basketToastVisible = false
    var selectedTab: Tab = .home

    enum Tab: Hashable {
        case home, shop, cart, wishlist, account
    }

    private let authService = AuthService()
    private let cartService = CartService()
    private let productService = ProductService()
    private let regionService = RegionService()

    func bootstrap() async {
        isBootstrapping = true
        bootstrapError = nil
        wishlistIds = Set(LocalStore.stringArray(.wishlist))
        do {
            regionId = try await regionService.ensureRegionId()
            if let regions = try? await regionService.listRegions(),
               let match = regions.first(where: { $0.id == regionId }) {
                currencyCode = match.currencyCode ?? "eur"
            }
            async let customerTask = authService.restoreSession()
            async let cartTask = cartService.ensureCart()
            async let categoriesTask = productService.listCategories()
            async let collectionsTask = productService.listCollections()

            customer = await customerTask
            cart = try await cartTask
            categories = try await categoriesTask
            collections = try await collectionsTask
        } catch {
            bootstrapError = APIError.from(error).localizedDescription
        }
        isBootstrapping = false
    }

    func refreshCart() async {
        do {
            cart = try await cartService.ensureCart()
        } catch {
            // Keep last known cart; surface via callers when needed.
        }
    }

    func addToCart(variantId: String, quantity: Int = 1) async throws {
        cart = try await cartService.addLineItem(variantId: variantId, quantity: quantity)
        showBasketToast()
    }

    func updateQuantity(lineId: String, quantity: Int) async throws {
        cart = try await cartService.updateLineItem(lineId: lineId, quantity: quantity)
    }

    func removeLine(lineId: String) async throws {
        cart = try await cartService.removeLineItem(lineId: lineId)
    }

    func setCustomer(_ customer: StoreCustomer?) {
        self.customer = customer
    }

    func logout() async {
        await authService.logout()
        customer = nil
    }

    func clearCartAfterOrder() {
        cartService.clearLocalCart()
        cart = nil
        Task { await refreshCart() }
    }

    func toggleWishlist(productId: String) {
        if wishlistIds.contains(productId) {
            wishlistIds.remove(productId)
        } else {
            wishlistIds.insert(productId)
        }
        LocalStore.set(Array(wishlistIds), for: .wishlist)
    }

    func isWishlisted(_ productId: String) -> Bool {
        wishlistIds.contains(productId)
    }

    private func showBasketToast() {
        basketToastVisible = true
        Task {
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            basketToastVisible = false
        }
    }
}

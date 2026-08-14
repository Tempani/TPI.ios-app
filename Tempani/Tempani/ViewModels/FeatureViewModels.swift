import Foundation
import Observation

@MainActor
@Observable
final class ShopViewModel {
    var products: [StoreProduct] = []
    var count: Int = 0
    var isLoading = false
    var isLoadingMore = false
    var errorMessage: String?
    var searchText = ""
    var selectedCategoryId: String?
    var selectedCategoryHandle: String?
    var sort: SortOption = .featured
    var offset = 0

    enum SortOption: String, CaseIterable, Identifiable {
        case featured
        case priceAsc
        case priceDesc
        case titleAsc
        case titleDesc

        var id: String { rawValue }

        var label: String {
            switch self {
            case .featured: return "Featured"
            case .priceAsc: return "Price ↑"
            case .priceDesc: return "Price ↓"
            case .titleAsc: return "Name A–Z"
            case .titleDesc: return "Name Z–A"
            }
        }
    }

    private let productService = ProductService()
    private let pageSize = 24

    func load(regionId: String?, refresh: Bool = true) async {
        if refresh {
            isLoading = true
            offset = 0
        } else {
            isLoadingMore = true
        }
        errorMessage = nil
        do {
            let result = try await productService.listProducts(
                regionId: regionId,
                query: searchText.isEmpty ? nil : searchText,
                categoryId: selectedCategoryId,
                limit: pageSize,
                offset: offset,
                preferCache: !refresh
            )
            let sorted = sortProducts(result.products)
            if refresh {
                products = sorted
            } else {
                products.append(contentsOf: sorted)
            }
            count = result.count
            offset = products.count
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isLoading = false
        isLoadingMore = false
    }

    func applySort() {
        products = sortProducts(products)
    }

    private func sortProducts(_ items: [StoreProduct]) -> [StoreProduct] {
        switch sort {
        case .featured:
            return items
        case .priceAsc:
            return items.sorted { ($0.lowestPrice?.amount ?? .infinity) < ($1.lowestPrice?.amount ?? .infinity) }
        case .priceDesc:
            return items.sorted { ($0.lowestPrice?.amount ?? 0) > ($1.lowestPrice?.amount ?? 0) }
        case .titleAsc:
            return items.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .titleDesc:
            return items.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedDescending }
        }
    }
}

@MainActor
@Observable
final class ProductDetailViewModel {
    var product: StoreProduct?
    var selectedVariant: StoreVariant?
    var selectedOptions: [String: String] = [:]
    var quantity = 1
    var isLoading = false
    var isAdding = false
    var errorMessage: String?
    var addedToast = false

    private let productService = ProductService()

    func load(productId: String, regionId: String?) async {
        isLoading = true
        errorMessage = nil
        do {
            let product = try await productService.retrieveProduct(id: productId, regionId: regionId)
            self.product = product
            selectedVariant = product.variants?.first
            if let options = selectedVariant?.options {
                for option in options {
                    if let optionId = option.optionId, let value = option.value {
                        selectedOptions[optionId] = value
                    }
                }
            }
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isLoading = false
    }

    func selectOption(optionId: String, value: String) {
        selectedOptions[optionId] = value
        guard let variants = product?.variants else { return }
        selectedVariant = variants.first { variant in
            let opts = variant.options ?? []
            return selectedOptions.allSatisfy { key, val in
                opts.contains { $0.optionId == key && $0.value == val }
            }
        } ?? selectedVariant
    }
}

@MainActor
@Observable
final class AuthViewModel {
    var email = ""
    var password = ""
    var firstName = ""
    var lastName = ""
    var isLoading = false
    var errorMessage: String?

    private let authService = AuthService()

    func login(into store: AppStore) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let customer = try await authService.login(email: email.trimmingCharacters(in: .whitespaces), password: password)
            store.setCustomer(customer)
            return true
        } catch {
            errorMessage = APIError.from(error).localizedDescription
            return false
        }
    }

    func register(into store: AppStore) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let customer = try await authService.register(
                email: email.trimmingCharacters(in: .whitespaces),
                password: password,
                firstName: firstName,
                lastName: lastName
            )
            store.setCustomer(customer)
            return true
        } catch {
            errorMessage = APIError.from(error).localizedDescription
            return false
        }
    }
}

@MainActor
@Observable
final class CheckoutViewModel {
    var email = ""
    var address = StoreAddress(countryCode: "nl")
    var shippingOptions: [StoreShippingOption] = []
    var selectedShippingId = ""
    var paymentProviders: [StorePaymentProvider] = []
    var selectedPaymentId = ""
    var discountCode = ""
    var isReady = false
    var isSubmitting = false
    var errorMessage: String?
    var paymentURL: URL?
    var completedOrder: StoreOrder?

    private let cartService = CartService()
    private let checkoutService = CheckoutService()

    func bootstrap(cart: StoreCart?, customer: StoreCustomer?) async {
        if let customer {
            email = customer.email
            address.firstName = customer.firstName
            address.lastName = customer.lastName
            address.phone = customer.phone
        }
        guard let cart else { return }
        isReady = false
        errorMessage = nil
        do {
            shippingOptions = try await cartService.listShippingOptions(cartId: cart.id)
            if selectedShippingId.isEmpty {
                selectedShippingId = shippingOptions.first?.id ?? ""
            }
            if let regionId = cart.regionId {
                paymentProviders = try await checkoutService.listPaymentProviders(regionId: regionId)
                if selectedPaymentId.isEmpty {
                    selectedPaymentId = paymentProviders.first?.id ?? ""
                }
            }
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isReady = true
    }

    var canPlace: Bool {
        !email.isEmpty
            && !(address.firstName ?? "").isEmpty
            && !(address.lastName ?? "").isEmpty
            && !(address.address1 ?? "").isEmpty
            && !(address.city ?? "").isEmpty
            && !(address.postalCode ?? "").isEmpty
            && !(address.countryCode ?? "").isEmpty
            && !selectedShippingId.isEmpty
            && !selectedPaymentId.isEmpty
    }

    func applyDiscount() async {
        guard !discountCode.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        do {
            _ = try await cartService.update([
                "promo_codes": .array([.string(discountCode.trimmingCharacters(in: .whitespaces))])
            ])
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
    }

    func placeOrder(store: AppStore) async {
        guard canPlace else { return }
        isSubmitting = true
        errorMessage = nil
        paymentURL = nil
        defer { isSubmitting = false }

        do {
            var codes: [String] = []
            let trimmed = discountCode.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { codes.append(trimmed) }

            let cart = try await checkoutService.prepareCheckout(
                email: email,
                address: address,
                shippingOptionId: selectedShippingId,
                promoCodes: codes
            )
            store.cart = cart

            let collection = try await checkoutService.initiatePaymentSession(
                cart: cart,
                providerId: selectedPaymentId
            )
            let session = collection.paymentSessions?.first(where: { $0.providerId == selectedPaymentId })
                ?? collection.paymentSessions?.first

            if let redirect = session?.redirectURL {
                paymentURL = redirect
                return
            }

            // System / non-redirect provider — complete immediately.
            try await completePayment(store: store)
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
    }

    func completePayment(store: AppStore) async throws {
        let result = try await cartService.complete()
        if result.type == "order", let order = result.order {
            completedOrder = order
            store.clearCartAfterOrder()
            return
        }
        throw APIError.checkoutFailed("Payment is still pending. Please try again or choose another method.")
    }

    func handlePaymentReturn(status: String?, store: AppStore) async {
        if let status, ["failed", "canceled", "cancelled", "expired"].contains(status.lowercased()) {
            errorMessage = APIError.paymentFailed("Payment \(status). Your basket is unchanged.").localizedDescription
            return
        }
        do {
            try await completePayment(store: store)
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
    }
}

@MainActor
@Observable
final class OrdersViewModel {
    var orders: [StoreOrder] = []
    var isLoading = false
    var errorMessage: String?

    private let orderService = OrderService()

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            orders = try await orderService.listOrders()
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isLoading = false
    }

    func detail(id: String) async throws -> StoreOrder {
        try await orderService.retrieve(orderId: id)
    }
}

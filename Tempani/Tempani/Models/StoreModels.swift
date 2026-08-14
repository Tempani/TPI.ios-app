import Foundation

// MARK: - Flexible money decoding (Medusa may return Int minor units or Double major units)

struct FlexibleAmount: Codable, Hashable, Sendable {
    let value: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let d = try? container.decode(Double.self) {
            value = d
        } else if let i = try? container.decode(Int.self) {
            value = Double(i)
        } else if let s = try? container.decode(String.self), let d = Double(s) {
            value = d
        } else {
            value = 0
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

// MARK: - Products

struct ProductsResponse: Codable, Sendable {
    let products: [StoreProduct]
    let count: Int?
    let limit: Int?
    let offset: Int?
}

struct ProductResponse: Decodable, Sendable {
    let product: StoreProduct
}

struct StoreProduct: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String
    let handle: String?
    let description: String?
    let thumbnail: String?
    let status: String?
    let images: [StoreImage]?
    let options: [StoreProductOption]?
    let variants: [StoreVariant]?
    let categories: [StoreCategory]?
    let collection: StoreCollection?
    let metadata: [String: JSONValue]?
    let createdAt: Date?
    let updatedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, title, handle, description, thumbnail, status
        case images, options, variants, categories, collection, metadata
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var primaryImageURL: URL? {
        if let thumbnail, let url = URL(string: thumbnail) { return url }
        if let first = images?.first?.url, let url = URL(string: first) { return url }
        return nil
    }

    var lowestPrice: (amount: Double, currency: String)? {
        let priced = (variants ?? []).compactMap { $0.displayPrice }
        guard let first = priced.min(by: { $0.amount < $1.amount }) else { return nil }
        return first
    }

    var isPublished: Bool {
        guard let status else { return true }
        return status == "published"
    }
}

struct StoreImage: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let url: String?
}

struct StoreProductOption: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String?
    let values: [StoreOptionValue]?
}

struct StoreOptionValue: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let value: String?
}

struct StoreVariant: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String?
    let sku: String?
    let manageInventory: Bool?
    let allowBackorder: Bool?
    let inventoryQuantity: Int?
    let options: [StoreVariantOption]?
    let prices: [StorePrice]?
    let calculatedPrice: StoreCalculatedPrice?

    enum CodingKeys: String, CodingKey {
        case id, title, sku, options, prices
        case manageInventory = "manage_inventory"
        case allowBackorder = "allow_backorder"
        case inventoryQuantity = "inventory_quantity"
        case calculatedPrice = "calculated_price"
    }

    var displayPrice: (amount: Double, currency: String)? {
        if let calc = calculatedPrice?.calculatedAmount?.value,
           let currency = calculatedPrice?.currencyCode {
            return (calc, currency)
        }
        if let price = prices?.first, let amount = price.amount?.value {
            return (amount, price.currencyCode ?? "eur")
        }
        return nil
    }

    var isInStock: Bool {
        if manageInventory == false { return true }
        if allowBackorder == true { return true }
        if let qty = inventoryQuantity { return qty > 0 }
        return true
    }
}

struct StoreVariantOption: Codable, Hashable, Sendable {
    let optionId: String?
    let value: String?

    enum CodingKeys: String, CodingKey {
        case optionId = "option_id"
        case value
    }
}

struct StorePrice: Codable, Hashable, Sendable {
    let id: String?
    let amount: FlexibleAmount?
    let currencyCode: String?

    enum CodingKeys: String, CodingKey {
        case id, amount
        case currencyCode = "currency_code"
    }
}

struct StoreCalculatedPrice: Codable, Hashable, Sendable {
    let calculatedAmount: FlexibleAmount?
    let originalAmount: FlexibleAmount?
    let currencyCode: String?

    enum CodingKeys: String, CodingKey {
        case calculatedAmount = "calculated_amount"
        case originalAmount = "original_amount"
        case currencyCode = "currency_code"
    }
}

// MARK: - Categories / Collections

struct CategoriesResponse: Codable, Sendable {
    let productCategories: [StoreCategory]

    enum CodingKeys: String, CodingKey {
        case productCategories = "product_categories"
    }
}

struct StoreCategory: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String
    let handle: String?
    let description: String?
    let parentCategoryId: String?
    let categoryChildren: [StoreCategory]?

    enum CodingKeys: String, CodingKey {
        case id, name, handle, description
        case parentCategoryId = "parent_category_id"
        case categoryChildren = "category_children"
    }
}

struct CollectionsResponse: Codable, Sendable {
    let collections: [StoreCollection]
}

struct StoreCollection: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String
    let handle: String?
}

// MARK: - Regions

struct RegionsResponse: Decodable, Sendable {
    let regions: [StoreRegion]
}

struct StoreRegion: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String?
    let currencyCode: String?
    let countries: [StoreCountry]?

    enum CodingKeys: String, CodingKey {
        case id, name, countries
        case currencyCode = "currency_code"
    }
}

struct StoreCountry: Codable, Hashable, Sendable {
    let iso2: String?
    let displayName: String?

    enum CodingKeys: String, CodingKey {
        case iso2 = "iso_2"
        case displayName = "display_name"
    }
}

// MARK: - Auth / Customer

struct AuthTokenResponse: Decodable, Sendable {
    let token: String?
    let location: String?
}

struct CustomerResponse: Decodable, Sendable {
    let customer: StoreCustomer
}

struct StoreCustomer: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let email: String
    let firstName: String?
    let lastName: String?
    let phone: String?

    enum CodingKeys: String, CodingKey {
        case id, email, phone
        case firstName = "first_name"
        case lastName = "last_name"
    }

    var displayName: String {
        let parts = [firstName, lastName].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? email : parts.joined(separator: " ")
    }
}

struct AddressesResponse: Decodable, Sendable {
    let addresses: [StoreAddress]
}

struct AddressResponse: Decodable, Sendable {
    let address: StoreAddress
}

struct StoreAddress: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var firstName: String?
    var lastName: String?
    var address1: String?
    var address2: String?
    var city: String?
    var postalCode: String?
    var countryCode: String?
    var phone: String?
    var company: String?
    var province: String?

    enum CodingKeys: String, CodingKey {
        case id, city, phone, company, province
        case firstName = "first_name"
        case lastName = "last_name"
        case address1 = "address_1"
        case address2 = "address_2"
        case postalCode = "postal_code"
        case countryCode = "country_code"
    }

    init(
        id: String? = nil,
        firstName: String? = nil,
        lastName: String? = nil,
        address1: String? = nil,
        address2: String? = nil,
        city: String? = nil,
        postalCode: String? = nil,
        countryCode: String? = nil,
        phone: String? = nil,
        company: String? = nil,
        province: String? = nil
    ) {
        self.id = id ?? UUID().uuidString
        self.firstName = firstName
        self.lastName = lastName
        self.address1 = address1
        self.address2 = address2
        self.city = city
        self.postalCode = postalCode
        self.countryCode = countryCode
        self.phone = phone
        self.company = company
        self.province = province
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        firstName = try container.decodeIfPresent(String.self, forKey: .firstName)
        lastName = try container.decodeIfPresent(String.self, forKey: .lastName)
        address1 = try container.decodeIfPresent(String.self, forKey: .address1)
        address2 = try container.decodeIfPresent(String.self, forKey: .address2)
        city = try container.decodeIfPresent(String.self, forKey: .city)
        postalCode = try container.decodeIfPresent(String.self, forKey: .postalCode)
        countryCode = try container.decodeIfPresent(String.self, forKey: .countryCode)
        phone = try container.decodeIfPresent(String.self, forKey: .phone)
        company = try container.decodeIfPresent(String.self, forKey: .company)
        province = try container.decodeIfPresent(String.self, forKey: .province)
    }
}

// MARK: - Cart

struct CartResponse: Decodable, Sendable {
    let cart: StoreCart
}

struct StoreCart: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let email: String?
    let regionId: String?
    let currencyCode: String?
    let items: [StoreCartItem]?
    let subtotal: FlexibleAmount?
    let shippingTotal: FlexibleAmount?
    let taxTotal: FlexibleAmount?
    let discountTotal: FlexibleAmount?
    let total: FlexibleAmount?
    let shippingAddress: StoreAddress?
    let billingAddress: StoreAddress?
    let shippingMethods: [StoreShippingMethod]?
    let paymentCollection: StorePaymentCollection?
    let promotions: [StorePromotion]?

    enum CodingKeys: String, CodingKey {
        case id, email, items, promotions
        case regionId = "region_id"
        case currencyCode = "currency_code"
        case subtotal
        case shippingTotal = "shipping_total"
        case taxTotal = "tax_total"
        case discountTotal = "discount_total"
        case total
        case shippingAddress = "shipping_address"
        case billingAddress = "billing_address"
        case shippingMethods = "shipping_methods"
        case paymentCollection = "payment_collection"
    }

    var itemCount: Int {
        (items ?? []).reduce(0) { $0 + $1.quantity }
    }
}

struct StoreCartItem: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let title: String?
    let productTitle: String?
    let thumbnail: String?
    let quantity: Int
    let variantId: String?
    let unitPrice: FlexibleAmount?
    let total: FlexibleAmount?
    let variant: StoreVariant?
    let product: StoreProduct?

    enum CodingKeys: String, CodingKey {
        case id, title, thumbnail, quantity, variant, product, total
        case productTitle = "product_title"
        case variantId = "variant_id"
        case unitPrice = "unit_price"
    }

    var imageURL: URL? {
        if let thumbnail, let url = URL(string: thumbnail) { return url }
        return product?.primaryImageURL
    }
}

struct StoreShippingMethod: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String?
    let amount: FlexibleAmount?
}

struct StorePromotion: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let code: String?
}

struct ShippingOptionsResponse: Decodable, Sendable {
    let shippingOptions: [StoreShippingOption]

    enum CodingKeys: String, CodingKey {
        case shippingOptions = "shipping_options"
    }
}

struct StoreShippingOption: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String?
    let amount: FlexibleAmount?
    let priceType: String?

    enum CodingKeys: String, CodingKey {
        case id, name, amount
        case priceType = "price_type"
    }
}

struct PaymentProvidersResponse: Decodable, Sendable {
    let paymentProviders: [StorePaymentProvider]

    enum CodingKeys: String, CodingKey {
        case paymentProviders = "payment_providers"
    }
}

struct StorePaymentProvider: Identifiable, Codable, Hashable, Sendable {
    let id: String

    var label: String {
        let lower = id.lowercased()
        if lower.contains("ideal") { return "iDEAL" }
        if lower.contains("card") { return "Card" }
        if lower.contains("paypal") { return "PayPal" }
        if lower.contains("bancontact") { return "Bancontact" }
        if lower.contains("apple") { return "Apple Pay" }
        if lower.contains("giftcard") { return "Gift card" }
        if lower.contains("hosted") { return "Mollie Checkout" }
        if lower.contains("mollie") { return "Mollie" }
        if lower.contains("system") { return "Test payment" }
        return id
    }
}

struct PaymentCollectionResponse: Decodable, Sendable {
    let paymentCollection: StorePaymentCollection

    enum CodingKeys: String, CodingKey {
        case paymentCollection = "payment_collection"
    }
}

struct StorePaymentCollection: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let paymentSessions: [StorePaymentSession]?

    enum CodingKeys: String, CodingKey {
        case id
        case paymentSessions = "payment_sessions"
    }
}

struct StorePaymentSession: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let providerId: String?
    let status: String?
    let data: [String: JSONValue]?

    enum CodingKeys: String, CodingKey {
        case id, data, status
        case providerId = "provider_id"
    }

    var redirectURL: URL? {
        guard let data else { return nil }
        let keys = ["checkout_url", "redirect_url", "redirectUrl"]
        for key in keys {
            if case let .string(value)? = data[key], let url = URL(string: value) {
                return url
            }
        }
        if case let .object(links)? = data["_links"],
           case let .object(checkout)? = links["checkout"],
           case let .string(href)? = checkout["href"],
           let url = URL(string: href) {
            return url
        }
        return nil
    }
}

struct CompleteCartResponse: Decodable, Sendable {
    let type: String
    let order: StoreOrder?
    let cart: StoreCart?
}

// MARK: - Orders

struct OrdersResponse: Decodable, Sendable {
    let orders: [StoreOrder]
    let count: Int?
}

struct OrderResponse: Decodable, Sendable {
    let order: StoreOrder
}

struct StoreOrder: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let displayId: Int?
    let status: String?
    let paymentStatus: String?
    let fulfillmentStatus: String?
    let currencyCode: String?
    let createdAt: Date?
    let email: String?
    let items: [StoreCartItem]?
    let subtotal: FlexibleAmount?
    let shippingTotal: FlexibleAmount?
    let taxTotal: FlexibleAmount?
    let discountTotal: FlexibleAmount?
    let total: FlexibleAmount?
    let shippingAddress: StoreAddress?
    let billingAddress: StoreAddress?

    enum CodingKeys: String, CodingKey {
        case id, status, email, items, subtotal, total
        case displayId = "display_id"
        case paymentStatus = "payment_status"
        case fulfillmentStatus = "fulfillment_status"
        case currencyCode = "currency_code"
        case createdAt = "created_at"
        case shippingTotal = "shipping_total"
        case taxTotal = "tax_total"
        case discountTotal = "discount_total"
        case shippingAddress = "shipping_address"
        case billingAddress = "billing_address"
    }

    var orderNumber: String {
        if let displayId { return "#\(displayId)" }
        return String(id.suffix(8)).uppercased()
    }
}

// MARK: - JSONValue

enum JSONValue: Codable, Hashable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let b = try? container.decode(Bool.self) {
            self = .bool(b)
        } else if let i = try? container.decode(Int.self) {
            self = .number(Double(i))
        } else if let d = try? container.decode(Double.self) {
            self = .number(d)
        } else if let s = try? container.decode(String.self) {
            self = .string(s)
        } else if let o = try? container.decode([String: JSONValue].self) {
            self = .object(o)
        } else if let a = try? container.decode([JSONValue].self) {
            self = .array(a)
        } else {
            self = .null
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .number(let n): try container.encode(n)
        case .bool(let b): try container.encode(b)
        case .object(let o): try container.encode(o)
        case .array(let a): try container.encode(a)
        case .null: try container.encodeNil()
        }
    }
}

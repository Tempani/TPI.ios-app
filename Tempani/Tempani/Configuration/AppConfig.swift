import Foundation

enum AppConfig {
    static let brandName = "Tempani"
    static let tagline = "Luxury wine & lifestyle, curated with restraint."

    static let productFields =
        "*variants.calculated_price,*variants.prices,*images,*options,*categories,*collection,+metadata,+status"
    static let cartFields =
        "*items,*items.variant,*items.product,*region,*shipping_address,*billing_address,*shipping_methods,*payment_collection,*payment_collection.payment_sessions,+promotions"
    static let orderFields =
        "*items,*shipping_address,*billing_address,*shipping_methods,+payment_status,+fulfillment_status"

    static let placeholderImageURL = URL(
        string: "https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=1200&q=80"
    )!
    static let heroImageURL = URL(
        string: "https://images.unsplash.com/photo-1506377247377-2a5b3b417ebb?auto=format&fit=crop&w=2400&q=80"
    )!
    static let editorialImageURL = URL(
        string: "https://images.unsplash.com/photo-1474722883778-792e7990302f?auto=format&fit=crop&w=1600&q=80"
    )!

    /// Custom URL scheme for Mollie return (also register Universal Links in Associated Domains).
    static let urlScheme = "tempani"
    static let paymentReturnHostPath = "checkout/payment"
    static let paymentReturnURL = URL(string: "tempani://checkout/payment")!

    static let supportedCountryCodes = ["nl", "be", "gb", "de", "fr", "es", "it", "dk", "se"]

    static let defaultPageSize = 24
    static let catalogueCacheTTL: TimeInterval = 120
}

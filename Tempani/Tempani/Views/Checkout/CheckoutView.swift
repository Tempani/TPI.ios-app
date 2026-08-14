import SwiftUI
import SafariServices

struct CheckoutView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var model = CheckoutViewModel()
    @State private var safariURL: IdentifiableURL?
    @State private var showConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Checkout")
                    .font(TempaniTheme.Fonts.display(36))
                    .padding(.horizontal, 20)

                if let error = model.errorMessage {
                    ErrorBanner(message: error)
                }

                if !model.isReady {
                    ProgressView().tint(TempaniTheme.accent).frame(maxWidth: .infinity)
                } else {
                    contactSection
                    addressSection
                    shippingSection
                    paymentSection
                    promoSection
                    orderSummary
                    TempaniButton(
                        title: "Pay securely",
                        isLoading: model.isSubmitting
                    ) {
                        Task {
                            await model.placeOrder(store: store)
                            if model.completedOrder != nil {
                                showConfirmation = true
                            } else if let url = model.paymentURL {
                                safariURL = IdentifiableURL(url: url)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .disabled(!model.canPlace || model.isSubmitting)
                    .opacity(model.canPlace ? 1 : 0.5)
                }
            }
            .padding(.vertical, 20)
            .padding(.bottom, 40)
        }
        .background(TempaniTheme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await model.bootstrap(cart: store.cart, customer: store.customer)
        }
        .sheet(item: $safariURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .navigationDestination(isPresented: $showConfirmation) {
            if let order = model.completedOrder {
                OrderConfirmationView(order: order) {
                    dismiss()
                    store.selectedTab = .account
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .tempaniPaymentReturn)) { note in
            let status = note.userInfo?["status"] as? String
            safariURL = nil
            Task {
                await model.handlePaymentReturn(status: status, store: store)
                if model.completedOrder != nil {
                    showConfirmation = true
                }
            }
        }
    }

    private var contactSection: some View {
        section("Contact") {
            field("Email", text: $model.email)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
        }
    }

    private var addressSection: some View {
        section("Shipping address") {
            field("First name", text: Binding(
                get: { model.address.firstName ?? "" },
                set: { model.address.firstName = $0 }
            ))
            field("Last name", text: Binding(
                get: { model.address.lastName ?? "" },
                set: { model.address.lastName = $0 }
            ))
            field("Address", text: Binding(
                get: { model.address.address1 ?? "" },
                set: { model.address.address1 = $0 }
            ))
            field("Apartment, suite (optional)", text: Binding(
                get: { model.address.address2 ?? "" },
                set: { model.address.address2 = $0 }
            ))
            HStack(spacing: 12) {
                field("City", text: Binding(
                    get: { model.address.city ?? "" },
                    set: { model.address.city = $0 }
                ))
                field("Postal code", text: Binding(
                    get: { model.address.postalCode ?? "" },
                    set: { model.address.postalCode = $0 }
                ))
            }
            Picker(
                "Country",
                selection: Binding(
                    get: { model.address.countryCode ?? "nl" },
                    set: { model.address.countryCode = $0 }
                )
            ) {
                ForEach(AppConfig.supportedCountryCodes, id: \.self) { code in
                    Text(code.uppercased()).tag(code)
                }
            }
            .pickerStyle(.menu)
            field("Phone", text: Binding(
                get: { model.address.phone ?? "" },
                set: { model.address.phone = $0 }
            ))
            .keyboardType(.phonePad)
        }
    }

    private var shippingSection: some View {
        section("Shipping") {
            if model.shippingOptions.isEmpty {
                Text("No shipping options available for this address yet.")
                    .font(TempaniTheme.Fonts.body(13))
                    .foregroundStyle(TempaniTheme.muted)
            } else {
                ForEach(model.shippingOptions) { option in
                    selectionRow(
                        title: option.name ?? "Shipping",
                        subtitle: MoneyFormatter.string(amount: option.amount, currencyCode: store.cart?.currencyCode),
                        selected: model.selectedShippingId == option.id
                    ) {
                        model.selectedShippingId = option.id
                    }
                }
            }
        }
    }

    private var paymentSection: some View {
        section("Payment") {
            Text("Payments are processed securely by Mollie through Tempani’s Medusa backend. No private payment keys are stored in the app.")
                .font(TempaniTheme.Fonts.body(12))
                .foregroundStyle(TempaniTheme.muted)
            ForEach(model.paymentProviders) { provider in
                selectionRow(
                    title: provider.label,
                    subtitle: provider.id.contains("mollie") ? "Mollie" : "Medusa",
                    selected: model.selectedPaymentId == provider.id
                ) {
                    model.selectedPaymentId = provider.id
                }
            }
        }
    }

    private var promoSection: some View {
        section("Discount") {
            HStack {
                field("Promo code", text: $model.discountCode)
                Button("Apply") {
                    Task {
                        await model.applyDiscount()
                        await store.refreshCart()
                    }
                }
                .font(TempaniTheme.Fonts.body(13, weight: .semibold))
                .foregroundStyle(TempaniTheme.accent)
            }
        }
    }

    private var orderSummary: some View {
        section("Order") {
            ForEach(store.cart?.items ?? []) { item in
                HStack {
                    Text("\(item.quantity)× \(item.productTitle ?? item.title ?? "Item")")
                        .font(TempaniTheme.Fonts.body(13))
                    Spacer()
                    Text(MoneyFormatter.string(amount: item.total, currencyCode: store.cart?.currencyCode))
                        .font(TempaniTheme.Fonts.body(13, weight: .medium))
                }
            }
            Divider()
            HStack {
                Text("Total")
                    .font(TempaniTheme.Fonts.body(15, weight: .bold))
                Spacer()
                Text(MoneyFormatter.string(amount: store.cart?.total, currencyCode: store.cart?.currencyCode))
                    .font(TempaniTheme.Fonts.body(18, weight: .bold))
            }
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(TempaniTheme.Fonts.display(24))
                .padding(.horizontal, 20)
            VStack(alignment: .leading, spacing: 12) {
                content()
            }
            .padding(16)
            .background(TempaniTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal, 20)
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(TempaniTheme.Fonts.body(11, weight: .semibold))
                .foregroundStyle(TempaniTheme.muted)
            TextField(title, text: text)
                .font(TempaniTheme.Fonts.body(15))
                .padding(12)
                .background(TempaniTheme.bg)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func selectionRow(title: String, subtitle: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(TempaniTheme.Fonts.body(14, weight: .medium))
                        .foregroundStyle(TempaniTheme.ink)
                    Text(subtitle)
                        .font(TempaniTheme.Fonts.body(12))
                        .foregroundStyle(TempaniTheme.muted)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? TempaniTheme.accent : TempaniTheme.border)
            }
            .padding(12)
            .background(TempaniTheme.bg)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct OrderConfirmationView: View {
    let order: StoreOrder
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(TempaniTheme.success)
            Text("Order confirmed")
                .font(TempaniTheme.Fonts.display(34))
            Text("\(order.orderNumber) · \(MoneyFormatter.string(amount: order.total, currencyCode: order.currencyCode))")
                .font(TempaniTheme.Fonts.body(15))
                .foregroundStyle(TempaniTheme.muted)
            Text("Thank you for shopping with Tempani. Your order is available in Account → Orders on both WebFront and iOS.")
                .font(TempaniTheme.Fonts.body(14))
                .foregroundStyle(TempaniTheme.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            TempaniButton(title: "Continue") { onDone() }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
        }
        .background(TempaniTheme.bg)
        .navigationBarBackButtonHidden(true)
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

extension Notification.Name {
    static let tempaniPaymentReturn = Notification.Name("tempaniPaymentReturn")
}

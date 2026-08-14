import SwiftUI

struct AccountView: View {
    @Environment(AppStore.self) private var store
    @State private var showLogin = false
    @State private var showRegister = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    if store.customer == nil {
                        guestCard
                    } else {
                        signedInCard
                    }
                    links
                    envFooter
                }
                .padding(.vertical, 24)
            }
            .background(TempaniTheme.bg)
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showLogin) {
                AuthSheet(mode: .login)
            }
            .sheet(isPresented: $showRegister) {
                AuthSheet(mode: .register)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AppConfig.brandName.uppercased())
                .font(TempaniTheme.Fonts.body(12, weight: .semibold))
                .tracking(3)
                .foregroundStyle(TempaniTheme.accent)
            Text(store.customer == nil ? "Welcome" : "Good day, \(store.customer?.firstName ?? "there")")
                .font(TempaniTheme.Fonts.display(36))
            Text("One Tempani account across WebFront and iOS.")
                .font(TempaniTheme.Fonts.body(14))
                .foregroundStyle(TempaniTheme.muted)
        }
        .padding(.horizontal, 20)
    }

    private var guestCard: some View {
        VStack(spacing: 12) {
            TempaniButton(title: "Sign in") { showLogin = true }
            TempaniButton(title: "Create account", style: .secondary) { showRegister = true }
        }
        .padding(.horizontal, 20)
    }

    private var signedInCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.customer?.displayName ?? "")
                .font(TempaniTheme.Fonts.body(18, weight: .semibold))
            Text(store.customer?.email ?? "")
                .font(TempaniTheme.Fonts.body(14))
                .foregroundStyle(TempaniTheme.muted)
            Button("Sign out") {
                Task { await store.logout() }
            }
            .font(TempaniTheme.Fonts.body(13, weight: .semibold))
            .foregroundStyle(TempaniTheme.accent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(TempaniTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 20)
    }

    private var links: some View {
        VStack(spacing: 0) {
            if store.customer != nil {
                NavigationLink {
                    OrdersListView()
                } label: {
                    row("Orders", systemImage: "shippingbox")
                }
                NavigationLink {
                    AddressesView()
                } label: {
                    row("Addresses", systemImage: "mappin.and.ellipse")
                }
                NavigationLink {
                    ProfileEditView()
                } label: {
                    row("Profile", systemImage: "person")
                }
            }
            NavigationLink {
                WishlistView()
            } label: {
                row("Wishlist", systemImage: "bookmark")
            }
        }
        .background(TempaniTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 20)
    }

    private func row(_ title: String, systemImage: String) -> some View {
        HStack {
            Image(systemName: systemImage)
                .frame(width: 24)
                .foregroundStyle(TempaniTheme.accent)
            Text(title)
                .font(TempaniTheme.Fonts.body(15, weight: .medium))
                .foregroundStyle(TempaniTheme.ink)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(TempaniTheme.muted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private var envFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("API · \(AppEnvironment.current.displayName)")
                .font(TempaniTheme.Fonts.body(11, weight: .semibold))
                .foregroundStyle(TempaniTheme.muted)
            Text(AppEnvironment.current.apiBaseURL.absoluteString)
                .font(TempaniTheme.Fonts.body(11))
                .foregroundStyle(TempaniTheme.muted)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }
}

struct AuthSheet: View {
    enum Mode { case login, register }
    let mode: Mode
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var model = AuthViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(mode == .login ? "Sign in" : "Create account")
                        .font(TempaniTheme.Fonts.display(32))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if mode == .register {
                        field("First name", text: $model.firstName)
                        field("Last name", text: $model.lastName)
                    }
                    field("Email", text: $model.email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                    SecureField("Password", text: $model.password)
                        .font(TempaniTheme.Fonts.body(15))
                        .padding(12)
                        .background(TempaniTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    if let error = model.errorMessage {
                        Text(error)
                            .font(TempaniTheme.Fonts.body(13))
                            .foregroundStyle(TempaniTheme.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    TempaniButton(
                        title: mode == .login ? "Sign in" : "Register",
                        isLoading: model.isLoading
                    ) {
                        Task {
                            let ok = mode == .login
                                ? await model.login(into: store)
                                : await model.register(into: store)
                            if ok { dismiss() }
                        }
                    }
                }
                .padding(20)
            }
            .background(TempaniTheme.bg)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text)
            .font(TempaniTheme.Fonts.body(15))
            .padding(12)
            .background(TempaniTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct OrdersListView: View {
    @State private var model = OrdersViewModel()

    var body: some View {
        Group {
            if model.isLoading && model.orders.isEmpty {
                LoadingOverlay()
            } else if model.orders.isEmpty {
                EmptyStateView(
                    title: "No orders yet",
                    message: model.errorMessage ?? "Orders placed on WebFront or iOS appear here.",
                    systemImage: "shippingbox"
                )
            } else {
                List(model.orders) { order in
                    NavigationLink {
                        OrderDetailView(orderId: order.id, preview: order)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(order.orderNumber)
                                    .font(TempaniTheme.Fonts.body(15, weight: .semibold))
                                Spacer()
                                Text(MoneyFormatter.string(amount: order.total, currencyCode: order.currencyCode))
                                    .font(TempaniTheme.Fonts.body(14, weight: .medium))
                            }
                            Text(order.status?.capitalized ?? "Order")
                                .font(TempaniTheme.Fonts.body(12))
                                .foregroundStyle(TempaniTheme.muted)
                            if let date = order.createdAt {
                                Text(date.formatted(date: .abbreviated, time: .shortened))
                                    .font(TempaniTheme.Fonts.body(12))
                                    .foregroundStyle(TempaniTheme.muted)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Orders")
        .task { await model.load() }
        .refreshable { await model.load() }
    }
}

struct OrderDetailView: View {
    let orderId: String
    var preview: StoreOrder?
    @State private var order: StoreOrder?
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        Group {
            if isLoading && order == nil {
                LoadingOverlay()
            } else if let order {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(order.orderNumber)
                            .font(TempaniTheme.Fonts.display(32))
                        metaRow("Status", order.status?.capitalized ?? "—")
                        metaRow("Payment", order.paymentStatus?.capitalized ?? "—")
                        metaRow("Fulfillment", order.fulfillmentStatus?.capitalized ?? "—")
                        if let date = order.createdAt {
                            metaRow("Date", date.formatted(date: .abbreviated, time: .shortened))
                        }

                        Text("Items")
                            .font(TempaniTheme.Fonts.display(24))
                        ForEach(order.items ?? []) { item in
                            HStack {
                                Text("\(item.quantity)× \(item.productTitle ?? item.title ?? "Item")")
                                Spacer()
                                Text(MoneyFormatter.string(amount: item.total, currencyCode: order.currencyCode))
                            }
                            .font(TempaniTheme.Fonts.body(14))
                        }

                        if let shipping = order.shippingAddress {
                            Text("Shipping")
                                .font(TempaniTheme.Fonts.display(24))
                            Text(addressText(shipping))
                                .font(TempaniTheme.Fonts.body(14))
                                .foregroundStyle(TempaniTheme.muted)
                        }

                        Divider()
                        metaRow("Subtotal", MoneyFormatter.string(amount: order.subtotal, currencyCode: order.currencyCode))
                        metaRow("Shipping", MoneyFormatter.string(amount: order.shippingTotal, currencyCode: order.currencyCode))
                        metaRow("Total", MoneyFormatter.string(amount: order.total, currencyCode: order.currencyCode))
                    }
                    .padding(20)
                }
            } else {
                EmptyStateView(title: "Order unavailable", message: errorMessage ?? "Could not load this order.")
            }
        }
        .background(TempaniTheme.bg)
        .navigationTitle("Order")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            order = preview
            isLoading = true
            do {
                order = try await OrdersViewModel().detail(id: orderId)
            } catch {
                errorMessage = APIError.from(error).localizedDescription
            }
            isLoading = false
        }
    }

    private func metaRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(TempaniTheme.muted)
            Spacer()
            Text(value).fontWeight(.medium)
        }
        .font(TempaniTheme.Fonts.body(14))
    }

    private func addressText(_ a: StoreAddress) -> String {
        [
            [a.firstName, a.lastName].compactMap { $0 }.joined(separator: " "),
            a.address1,
            a.address2,
            [a.postalCode, a.city].compactMap { $0 }.joined(separator: " "),
            a.countryCode?.uppercased(),
        ]
        .compactMap { $0 }
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }
}

struct AddressesView: View {
    @State private var addresses: [StoreAddress] = []
    @State private var errorMessage: String?
    @State private var isLoading = false
    private let auth = AuthService()

    var body: some View {
        Group {
            if isLoading && addresses.isEmpty {
                LoadingOverlay()
            } else if addresses.isEmpty {
                EmptyStateView(
                    title: "No saved addresses",
                    message: errorMessage ?? "Add an address for faster checkout.",
                    systemImage: "mappin.and.ellipse"
                )
            } else {
                List {
                    ForEach(addresses) { address in
                        VStack(alignment: .leading, spacing: 4) {
                            Text([address.firstName, address.lastName].compactMap { $0 }.joined(separator: " "))
                                .font(TempaniTheme.Fonts.body(15, weight: .semibold))
                            Text([address.address1, address.city, address.postalCode, address.countryCode?.uppercased()]
                                .compactMap { $0 }
                                .joined(separator: ", "))
                                .font(TempaniTheme.Fonts.body(13))
                                .foregroundStyle(TempaniTheme.muted)
                        }
                    }
                    .onDelete { indexSet in
                        Task {
                            for index in indexSet {
                                try? await auth.deleteAddress(id: addresses[index].id)
                            }
                            await load()
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Addresses")
        .task { await load() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink("Add") { AddressEditorView { await load() } }
            }
        }
    }

    private func load() async {
        isLoading = true
        do {
            addresses = try await auth.listAddresses()
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isLoading = false
    }
}

struct AddressEditorView: View {
    var onSave: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var address = StoreAddress(countryCode: "nl")
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            TextField("First name", text: Binding(get: { address.firstName ?? "" }, set: { address.firstName = $0 }))
            TextField("Last name", text: Binding(get: { address.lastName ?? "" }, set: { address.lastName = $0 }))
            TextField("Address", text: Binding(get: { address.address1 ?? "" }, set: { address.address1 = $0 }))
            TextField("City", text: Binding(get: { address.city ?? "" }, set: { address.city = $0 }))
            TextField("Postal code", text: Binding(get: { address.postalCode ?? "" }, set: { address.postalCode = $0 }))
            TextField("Country code", text: Binding(get: { address.countryCode ?? "nl" }, set: { address.countryCode = $0 }))
            if let errorMessage {
                Text(errorMessage).foregroundStyle(TempaniTheme.accent)
            }
        }
        .navigationTitle("New address")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    Task {
                        isSaving = true
                        defer { isSaving = false }
                        do {
                            _ = try await AuthService().createAddress(address)
                            await onSave()
                            dismiss()
                        } catch {
                            errorMessage = APIError.from(error).localizedDescription
                        }
                    }
                }
                .disabled(isSaving)
            }
        }
    }
}

struct ProfileEditView: View {
    @Environment(AppStore.self) private var store
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var message: String?
    @State private var isSaving = false

    var body: some View {
        Form {
            TextField("First name", text: $firstName)
            TextField("Last name", text: $lastName)
            TextField("Phone", text: $phone)
            if let message {
                Text(message).font(.footnote)
            }
            Button(isSaving ? "Saving…" : "Save") {
                Task {
                    isSaving = true
                    defer { isSaving = false }
                    do {
                        let customer = try await AuthService().updateCustomer(
                            firstName: firstName,
                            lastName: lastName,
                            phone: phone
                        )
                        store.setCustomer(customer)
                        message = "Profile updated."
                    } catch {
                        message = APIError.from(error).localizedDescription
                    }
                }
            }
        }
        .navigationTitle("Profile")
        .onAppear {
            firstName = store.customer?.firstName ?? ""
            lastName = store.customer?.lastName ?? ""
            phone = store.customer?.phone ?? ""
        }
    }
}

struct WishlistView: View {
    @Environment(AppStore.self) private var store
    @State private var products: [StoreProduct] = []
    @State private var isLoading = false

    var body: some View {
        Group {
            if store.wishlistIds.isEmpty {
                EmptyStateView(
                    title: "Wishlist is empty",
                    message: "Save bottles from product pages — stored locally on this device.",
                    systemImage: "bookmark"
                )
            } else if isLoading && products.isEmpty {
                LoadingOverlay()
            } else {
                List(products) { product in
                    NavigationLink {
                        ProductDetailView(productId: product.id)
                    } label: {
                        HStack(spacing: 12) {
                            RemoteImageView(url: product.primaryImageURL, contentMode: .fit)
                                .frame(width: 48, height: 64)
                                .background(TempaniTheme.surface)
                            Text(product.title)
                                .font(TempaniTheme.Fonts.body(14, weight: .medium))
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Wishlist")
        .task { await load() }
    }

    private func load() async {
        isLoading = true
        let service = ProductService()
        var loaded: [StoreProduct] = []
        for id in store.wishlistIds {
            if let product = try? await service.retrieveProduct(id: id, regionId: store.regionId) {
                loaded.append(product)
            }
        }
        products = loaded
        isLoading = false
    }
}

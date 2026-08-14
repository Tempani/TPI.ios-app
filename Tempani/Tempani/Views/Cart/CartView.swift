import SwiftUI

struct CartView: View {
    @Environment(AppStore.self) private var store
    @State private var errorMessage: String?
    @State private var isWorking = false

    var body: some View {
        NavigationStack {
            Group {
                if let items = store.cart?.items, !items.isEmpty {
                    list(items)
                } else {
                    EmptyStateView(
                        title: "Your basket is empty",
                        message: "Discover the Estate Selection and add a bottle when you’re ready.",
                        systemImage: "bag",
                        actionTitle: "Browse shop"
                    ) {
                        store.selectedTab = .shop
                    }
                }
            }
            .background(TempaniTheme.bg)
            .navigationTitle("Basket")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if let cart = store.cart, (cart.items?.isEmpty == false) {
                    checkoutBar(cart)
                }
            }
            .overlay {
                if isWorking { LoadingOverlay() }
            }
            .task { await store.refreshCart() }
            .refreshable { await store.refreshCart() }
        }
    }

    private func list(_ items: [StoreCartItem]) -> some View {
        List {
            if let errorMessage {
                ErrorBanner(message: errorMessage) {
                    Task { await store.refreshCart() }
                }
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            ForEach(items) { item in
                CartLineRow(item: item, currency: store.cart?.currencyCode) { quantity in
                    Task {
                        isWorking = true
                        defer { isWorking = false }
                        do {
                            try await store.updateQuantity(lineId: item.id, quantity: quantity)
                        } catch {
                            errorMessage = APIError.from(error).localizedDescription
                        }
                    }
                } onRemove: {
                    Task {
                        isWorking = true
                        defer { isWorking = false }
                        do {
                            try await store.removeLine(lineId: item.id)
                        } catch {
                            errorMessage = APIError.from(error).localizedDescription
                        }
                    }
                }
                .listRowInsets(EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            totals
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var totals: some View {
        VStack(spacing: 10) {
            totalRow("Subtotal", store.cart?.subtotal)
            totalRow("Shipping", store.cart?.shippingTotal)
            if (store.cart?.discountTotal?.value ?? 0) > 0 {
                totalRow("Discounts", store.cart?.discountTotal)
            }
            if (store.cart?.taxTotal?.value ?? 0) > 0 {
                totalRow("Tax", store.cart?.taxTotal)
            }
            Divider()
            HStack {
                Text("Total")
                    .font(TempaniTheme.Fonts.body(16, weight: .bold))
                Spacer()
                Text(MoneyFormatter.string(amount: store.cart?.total, currencyCode: store.cart?.currencyCode))
                    .font(TempaniTheme.Fonts.body(20, weight: .bold))
            }
        }
        .padding(.vertical, 8)
    }

    private func totalRow(_ title: String, _ amount: FlexibleAmount?) -> some View {
        HStack {
            Text(title)
                .font(TempaniTheme.Fonts.body(14))
                .foregroundStyle(TempaniTheme.muted)
            Spacer()
            Text(MoneyFormatter.string(amount: amount, currencyCode: store.cart?.currencyCode))
                .font(TempaniTheme.Fonts.body(14, weight: .medium))
        }
    }

    private func checkoutBar(_ cart: StoreCart) -> some View {
        VStack(spacing: 10) {
            NavigationLink {
                CheckoutView()
            } label: {
                Text("Checkout")
                    .font(TempaniTheme.Fonts.body(15, weight: .semibold))
                    .tracking(1.2)
                    .textCase(.uppercase)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(.white)
                    .background(TempaniTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: TempaniTheme.cornerRadius, style: .continuous))
            }
            Text("\(cart.itemCount) item\(cart.itemCount == 1 ? "" : "s") · \(MoneyFormatter.string(amount: cart.total, currencyCode: cart.currencyCode))")
                .font(TempaniTheme.Fonts.body(12))
                .foregroundStyle(TempaniTheme.muted)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
    }
}

private struct CartLineRow: View {
    let item: StoreCartItem
    let currency: String?
    let onChange: (Int) -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RemoteImageView(url: item.imageURL ?? AppConfig.placeholderImageURL, contentMode: .fit)
                .frame(width: 84, height: 110)
                .padding(8)
                .background(TempaniTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text(item.productTitle ?? item.title ?? "Item")
                    .font(TempaniTheme.Fonts.body(15, weight: .medium))
                    .foregroundStyle(TempaniTheme.ink)
                    .lineLimit(2)
                Text(MoneyFormatter.string(amount: item.total, currencyCode: currency))
                    .font(TempaniTheme.Fonts.body(16, weight: .bold))

                HStack(spacing: 14) {
                    Button { onChange(max(0, item.quantity - 1)) } label: {
                        Image(systemName: "minus")
                    }
                    Text("\(item.quantity)")
                        .font(TempaniTheme.Fonts.body(14, weight: .semibold))
                        .frame(minWidth: 16)
                    Button { onChange(item.quantity + 1) } label: {
                        Image(systemName: "plus")
                    }
                    Spacer()
                    Button("Remove", action: onRemove)
                        .font(TempaniTheme.Fonts.body(12, weight: .medium))
                        .foregroundStyle(TempaniTheme.muted)
                }
                .foregroundStyle(TempaniTheme.ink)
            }
        }
        .padding(.vertical, 4)
    }
}

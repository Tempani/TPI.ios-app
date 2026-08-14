import SwiftUI

struct ProductDetailView: View {
    let productId: String
    @Environment(AppStore.self) private var store
    @State private var model = ProductDetailViewModel()
    @State private var appear = false

    var body: some View {
        Group {
            if model.isLoading && model.product == nil {
                LoadingOverlay()
            } else if let product = model.product {
                content(product)
            } else {
                EmptyStateView(
                    title: "Unavailable",
                    message: model.errorMessage ?? "This product could not be loaded.",
                    systemImage: "exclamationmark.triangle"
                )
            }
        }
        .background(TempaniTheme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.toggleWishlist(productId: productId)
                } label: {
                    Image(systemName: store.isWishlisted(productId) ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(TempaniTheme.ink)
                }
            }
        }
        .task { await model.load(productId: productId, regionId: store.regionId) }
        .safeAreaInset(edge: .bottom) {
            if model.product != nil {
                footer
            }
        }
    }

    private func content(_ product: StoreProduct) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                TabView {
                    ForEach(imageURLs(product), id: \.absoluteString) { url in
                        RemoteImageView(url: url, contentMode: .fit)
                            .padding(28)
                            .frame(maxWidth: .infinity)
                            .frame(height: 360)
                            .background(TempaniTheme.surface)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
                .frame(height: 360)
                .opacity(appear ? 1 : 0)
                .onAppear {
                    withAnimation(.easeOut(duration: 0.55)) { appear = true }
                }

                VStack(alignment: .leading, spacing: 10) {
                    if let collection = product.collection?.title {
                        Text(collection.uppercased())
                            .font(TempaniTheme.Fonts.body(11, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(TempaniTheme.accent)
                    }
                    Text(product.title)
                        .font(TempaniTheme.Fonts.display(36))
                        .foregroundStyle(TempaniTheme.ink)

                    if let price = model.selectedVariant?.displayPrice ?? product.lowestPrice {
                        Text(MoneyFormatter.string(amount: price.amount, currencyCode: price.currency))
                            .font(TempaniTheme.Fonts.body(24, weight: .bold))
                    }

                    availabilityBadge
                }
                .padding(.horizontal, 20)

                if let options = product.options, !options.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(options) { option in
                            Text(option.title ?? "Option")
                                .font(TempaniTheme.Fonts.body(13, weight: .semibold))
                                .foregroundStyle(TempaniTheme.muted)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(option.values ?? []) { value in
                                        let selected = model.selectedOptions[option.id] == value.value
                                        Button {
                                            if let v = value.value {
                                                model.selectOption(optionId: option.id, value: v)
                                            }
                                        } label: {
                                            Text(value.value ?? "")
                                                .font(TempaniTheme.Fonts.body(13, weight: .medium))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                                .foregroundStyle(selected ? .white : TempaniTheme.ink)
                                                .background(selected ? TempaniTheme.accent : TempaniTheme.surface)
                                                .clipShape(Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }

                if let description = product.description, !description.isEmpty {
                    Text(description)
                        .font(TempaniTheme.Fonts.body(15))
                        .foregroundStyle(TempaniTheme.muted)
                        .lineSpacing(4)
                        .padding(.horizontal, 20)
                }

                specs(product)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 100)
            }
        }
    }

    private var availabilityBadge: some View {
        Group {
            if let variant = model.selectedVariant {
                Text(variant.isInStock ? "In stock" : "Out of stock")
                    .font(TempaniTheme.Fonts.body(12, weight: .semibold))
                    .foregroundStyle(variant.isInStock ? TempaniTheme.success : TempaniTheme.accent)
            }
        }
    }

    private func specs(_ product: StoreProduct) -> some View {
        let meta = product.metadata ?? [:]
        let alcohol = stringMeta(meta, "alcohol") ?? stringMeta(meta, "abv")
        let volume = stringMeta(meta, "volume") ?? model.selectedVariant?.title
        let ph = stringMeta(meta, "ph")

        return HStack(spacing: 24) {
            if let alcohol { spec(label: "Alcohol", value: alcohol) }
            if let volume { spec(label: "Volume", value: volume) }
            if let ph { spec(label: "PH", value: ph) }
        }
    }

    private func spec(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(TempaniTheme.Fonts.body(10, weight: .semibold))
                .tracking(1)
                .foregroundStyle(TempaniTheme.accent)
            Text(value)
                .font(TempaniTheme.Fonts.body(20, weight: .bold))
                .foregroundStyle(TempaniTheme.ink)
        }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            HStack(spacing: 16) {
                Button {
                    model.quantity = max(1, model.quantity - 1)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 36, height: 36)
                        .background(TempaniTheme.surface)
                        .clipShape(Circle())
                }
                Text("\(model.quantity)")
                    .font(TempaniTheme.Fonts.body(16, weight: .semibold))
                    .frame(minWidth: 20)
                Button {
                    model.quantity += 1
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 36, height: 36)
                        .background(TempaniTheme.surface)
                        .clipShape(Circle())
                }
            }
            .foregroundStyle(TempaniTheme.ink)

            TempaniButton(
                title: "Add to bag",
                isLoading: model.isAdding
            ) {
                Task {
                    guard let variant = model.selectedVariant else { return }
                    guard variant.isInStock else {
                        model.errorMessage = APIError.outOfStock.localizedDescription
                        return
                    }
                    model.isAdding = true
                    defer { model.isAdding = false }
                    do {
                        try await store.addToCart(variantId: variant.id, quantity: model.quantity)
                    } catch {
                        model.errorMessage = APIError.from(error).localizedDescription
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
    }

    private func imageURLs(_ product: StoreProduct) -> [URL] {
        var urls: [URL] = []
        if let primary = product.primaryImageURL { urls.append(primary) }
        for image in product.images ?? [] {
            if let s = image.url, let url = URL(string: s), !urls.contains(url) {
                urls.append(url)
            }
        }
        if urls.isEmpty { urls = [AppConfig.placeholderImageURL] }
        return urls
    }

    private func stringMeta(_ meta: [String: JSONValue], _ key: String) -> String? {
        guard let value = meta[key] else { return nil }
        switch value {
        case .string(let s): return s
        case .number(let n): return String(n)
        default: return nil
        }
    }
}

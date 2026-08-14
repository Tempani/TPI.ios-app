import SwiftUI

struct ShopView: View {
    @Environment(AppStore.self) private var store
    @State private var model = ShopViewModel()
    @State private var showSort = false

    private var chips: [(id: String?, title: String)] {
        var items: [(id: String?, title: String)] = [(nil, "All"), (nil, "For you")]
        // Unique second "For you" uses nil — distinguish by title selection below.
        items = [(nil, "All")]
        for category in store.categories {
            items.append((category.id, category.name))
        }
        return items
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                CategoryChipRow(
                    categories: chips,
                    selectedId: Binding(
                        get: { model.selectedCategoryId },
                        set: { model.selectedCategoryId = $0 }
                    )
                ) {
                    Task { await model.load(regionId: store.regionId, refresh: true) }
                }
                .padding(.bottom, 8)

                if let error = model.errorMessage {
                    ErrorBanner(message: error) {
                        Task { await model.load(regionId: store.regionId) }
                    }
                    .padding(.vertical, 8)
                }

                content
            }
            .background(TempaniTheme.bg)
            .navigationTitle("Shop")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(ShopViewModel.SortOption.allCases) { option in
                            Button(option.label) {
                                model.sort = option
                                model.applySort()
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .foregroundStyle(TempaniTheme.ink)
                    }
                }
            }
            .task { await model.load(regionId: store.regionId) }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(TempaniTheme.muted)
            TextField("Find wines…", text: $model.searchText)
                .font(TempaniTheme.Fonts.body(15))
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .onSubmit {
                    Task { await model.load(regionId: store.regionId, refresh: true) }
                }
            if !model.searchText.isEmpty {
                Button {
                    model.searchText = ""
                    Task { await model.load(regionId: store.regionId, refresh: true) }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(TempaniTheme.muted)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(TempaniTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var content: some View {
        if model.isLoading && model.products.isEmpty {
            LoadingOverlay()
        } else if model.products.isEmpty {
            EmptyStateView(
                title: "No bottles found",
                message: "Try another search or category. New arrivals appear here as soon as they are published in Medusa.",
                systemImage: "magnifyingglass",
                actionTitle: "Clear filters"
            ) {
                model.searchText = ""
                model.selectedCategoryId = nil
                Task { await model.load(regionId: store.regionId, refresh: true) }
            }
        } else {
            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)],
                    spacing: 24
                ) {
                    ForEach(model.products) { product in
                        NavigationLink {
                            ProductDetailView(productId: product.id)
                        } label: {
                            ProductCardView(
                                product: product,
                                currencyCode: store.currencyCode,
                                inBasket: store.cart?.items?.contains { $0.product?.id == product.id } == true,
                                onAdd: {
                                    Task {
                                        if let variant = product.variants?.first {
                                            try? await store.addToCart(variantId: variant.id)
                                        }
                                    }
                                },
                                onTap: {}
                            )
                        }
                        .buttonStyle(.plain)
                        .onAppear {
                            if product.id == model.products.last?.id,
                               model.products.count < model.count {
                                Task { await model.load(regionId: store.regionId, refresh: false) }
                            }
                        }
                    }
                }
                .padding(20)

                if model.isLoadingMore {
                    ProgressView().tint(TempaniTheme.accent).padding(.bottom, 24)
                }
            }
            .refreshable {
                await productRefresh()
            }
        }
    }

    private func productRefresh() async {
        await ProductService().invalidateCatalogueCache()
        await model.load(regionId: store.regionId, refresh: true)
    }
}

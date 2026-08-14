import SwiftUI

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @State private var featured: [StoreProduct] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var appear = false

    private let productService = ProductService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    hero
                        .opacity(appear ? 1 : 0)
                        .offset(y: appear ? 0 : 18)

                    categoriesStrip
                        .padding(.top, 28)
                        .opacity(appear ? 1 : 0)
                        .offset(y: appear ? 0 : 12)

                    if let errorMessage {
                        ErrorBanner(message: errorMessage) {
                            Task { await load() }
                        }
                        .padding(.top, 20)
                    }

                    featuredSection
                        .padding(.top, 28)
                        .opacity(appear ? 1 : 0)

                    editorial
                        .padding(.top, 36)
                        .padding(.bottom, 40)
                }
            }
            .background(TempaniTheme.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(AppConfig.brandName.uppercased())
                        .font(TempaniTheme.Fonts.body(14, weight: .semibold))
                        .tracking(4)
                }
            }
            .refreshable { await load(force: true) }
            .task {
                await load()
                withAnimation(.easeOut(duration: 0.65)) { appear = true }
            }
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RemoteImageView(url: AppConfig.heroImageURL, contentMode: .fill)
                .frame(height: 420)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.55), .black.opacity(0.15), .clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                }

            VStack(alignment: .leading, spacing: 14) {
                Text(AppConfig.brandName)
                    .font(TempaniTheme.Fonts.display(54))
                    .foregroundStyle(.white)
                Text(AppConfig.tagline)
                    .font(TempaniTheme.Fonts.body(15))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: 280, alignment: .leading)
                Button {
                    store.selectedTab = .shop
                } label: {
                    Text("Explore the selection")
                        .font(TempaniTheme.Fonts.body(13, weight: .semibold))
                        .tracking(1)
                        .textCase(.uppercase)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.18))
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(.white.opacity(0.5), lineWidth: 1)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(24)
        }
    }

    private var categoriesStrip: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeader(title: "Browse", subtitle: "Wine & lifestyle, curated with restraint.")
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(store.categories) { category in
                        Button {
                            store.selectedTab = .shop
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(TempaniTheme.surface)
                                    .frame(width: 150, height: 110)
                                    .overlay {
                                        Image(systemName: icon(for: category.handle))
                                            .font(.system(size: 28, weight: .light))
                                            .foregroundStyle(TempaniTheme.accent)
                                    }
                                Text(category.name)
                                    .font(TempaniTheme.Fonts.body(14, weight: .medium))
                                    .foregroundStyle(TempaniTheme.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                SectionHeader(title: "Featured")
                Spacer()
                Button("Shop all") { store.selectedTab = .shop }
                    .font(TempaniTheme.Fonts.body(13, weight: .semibold))
                    .foregroundStyle(TempaniTheme.accent)
            }
            .padding(.horizontal, 20)

            if isLoading && featured.isEmpty {
                ProgressView().tint(TempaniTheme.accent).frame(maxWidth: .infinity).padding()
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 24) {
                    ForEach(featured.prefix(6)) { product in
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
                    }
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private var editorial: some View {
        ZStack(alignment: .center) {
            RemoteImageView(url: AppConfig.editorialImageURL, contentMode: .fill)
                .frame(height: 280)
                .clipped()
                .overlay(Color.black.opacity(0.35))
            VStack(spacing: 10) {
                Text("Estate Selection")
                    .font(TempaniTheme.Fonts.display(36))
                    .foregroundStyle(.white)
                Text("Small-batch bottles chosen for character.")
                    .font(TempaniTheme.Fonts.body(14))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding()
        }
        .clipShape(RoundedRectangle(cornerRadius: 0))
        .padding(.horizontal, 0)
    }

    private func load(force: Bool = false) async {
        isLoading = true
        do {
            if force {
                await productService.invalidateCatalogueCache()
            }
            let result = try await productService.listProducts(
                regionId: store.regionId,
                limit: 12,
                preferCache: !force
            )
            featured = result.products
        } catch {
            errorMessage = APIError.from(error).localizedDescription
        }
        isLoading = false
    }

    private func icon(for handle: String?) -> String {
        switch handle {
        case "red-wine": return "wineglass.fill"
        case "white-wine": return "wineglass"
        case "sparkling": return "sparkles"
        case "lifestyle": return "leaf"
        default: return "square.grid.2x2"
        }
    }
}

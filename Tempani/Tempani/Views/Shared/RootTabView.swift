import SwiftUI

struct RootTabView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        ZStack(alignment: .bottom) {
            TabView(selection: $store.selectedTab) {
                HomeView()
                    .tabItem { Label("Home", systemImage: "square.grid.2x2") }
                    .tag(AppStore.Tab.home)

                ShopView()
                    .tabItem { Label("Shop", systemImage: "tag") }
                    .tag(AppStore.Tab.shop)

                CartView()
                    .tabItem {
                        Label("Basket", systemImage: "bag")
                    }
                    .badge(store.cart?.itemCount ?? 0)
                    .tag(AppStore.Tab.cart)

                NavigationStack {
                    WishlistView()
                }
                .tabItem { Label("Saved", systemImage: "bookmark") }
                .tag(AppStore.Tab.wishlist)

                AccountView()
                    .tabItem { Label("Account", systemImage: "person") }
                    .tag(AppStore.Tab.account)
            }
            .tint(TempaniTheme.accent)

            if store.basketToastVisible {
                BasketToast {
                    store.basketToastVisible = false
                    store.selectedTab = .cart
                }
                .padding(.bottom, 56)
                .zIndex(10)
            }
        }
    }
}

struct SplashView: View {
    var body: some View {
        ZStack {
            TempaniTheme.ink.ignoresSafeArea()
            VStack(spacing: 12) {
                Text(AppConfig.brandName)
                    .font(TempaniTheme.Fonts.display(48))
                    .foregroundStyle(.white)
                Text("Serving the selection")
                    .font(TempaniTheme.Fonts.body(13))
                    .tracking(2)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.7))
                ProgressView()
                    .tint(.white)
                    .padding(.top, 20)
            }
        }
    }
}

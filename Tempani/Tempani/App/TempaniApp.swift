import SwiftUI

@main
struct TempaniApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if store.isBootstrapping {
                    SplashView()
                } else {
                    RootTabView()
                }
            }
            .environment(store)
            .preferredColorScheme(.light)
            .task {
                await store.bootstrap()
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
        }
    }

    private func handleDeepLink(_ url: URL) {
        // tempani://checkout/payment?status=...
        // https://tempani.com/checkout/payment?status=...
        let path = url.path.lowercased()
        let host = url.host?.lowercased() ?? ""
        let isPaymentReturn =
            (url.scheme == AppConfig.urlScheme && host == "checkout" && path.contains("payment"))
            || path.contains("/checkout/payment")
            || (host == "checkout" && path.contains("payment"))

        guard isPaymentReturn else { return }

        let status = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?
            .first(where: { $0.name == "status" })?
            .value

        NotificationCenter.default.post(
            name: .tempaniPaymentReturn,
            object: nil,
            userInfo: status.map { ["status": $0] }
        )
        store.selectedTab = .cart
    }
}

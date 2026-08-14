import SwiftUI

struct RemoteImageView: View {
    let url: URL?
    var contentMode: ContentMode = .fit

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .empty:
                TempaniTheme.surface
                    .overlay { ProgressView().tint(TempaniTheme.accent) }
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            case .failure:
                TempaniTheme.surface
                    .overlay {
                        Image(systemName: "wineglass")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(TempaniTheme.muted)
                    }
            @unknown default:
                TempaniTheme.surface
            }
        }
    }
}

struct TempaniButton: View {
    let title: String
    var style: Style = .primary
    var isLoading: Bool = false
    let action: () -> Void

    enum Style {
        case primary, secondary, ghost
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .font(TempaniTheme.Fonts.body(15, weight: .semibold))
                    .tracking(1.2)
                    .textCase(.uppercase)
                    .opacity(isLoading ? 0 : 1)
                if isLoading {
                    ProgressView().tint(style == .primary ? .white : TempaniTheme.accent)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(foreground)
            .background(background)
            .overlay {
                if style == .secondary {
                    RoundedRectangle(cornerRadius: TempaniTheme.cornerRadius, style: .continuous)
                        .stroke(TempaniTheme.border, lineWidth: 1)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: TempaniTheme.cornerRadius, style: .continuous))
        }
        .disabled(isLoading)
        .buttonStyle(.plain)
    }

    private var foreground: Color {
        switch style {
        case .primary: return .white
        case .secondary, .ghost: return TempaniTheme.ink
        }
    }

    private var background: Color {
        switch style {
        case .primary: return TempaniTheme.accent
        case .secondary: return TempaniTheme.bg
        case .ghost: return .clear
        }
    }
}

struct CircularAddButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(TempaniTheme.accent)
                .clipShape(Circle())
                .shadow(color: TempaniTheme.accent.opacity(0.25), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add to basket")
    }
}

struct ProductCardView: View {
    let product: StoreProduct
    var currencyCode: String
    var inBasket: Bool
    var onAdd: () -> Void
    var onTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topLeading) {
                Button(action: onTap) {
                    RemoteImageView(url: product.primaryImageURL ?? AppConfig.placeholderImageURL, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                        .padding(16)
                        .background(TempaniTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: TempaniTheme.cardRadius, style: .continuous))
                }
                .buttonStyle(.plain)

                if inBasket {
                    Text("IN BASKET")
                        .font(TempaniTheme.Fonts.body(10, weight: .semibold))
                        .tracking(0.8)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(TempaniTheme.blush)
                        .foregroundStyle(TempaniTheme.accent)
                        .clipShape(Capsule())
                        .padding(10)
                }
            }

            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.title)
                        .font(TempaniTheme.Fonts.body(14, weight: .medium))
                        .foregroundStyle(TempaniTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let price = product.lowestPrice {
                        Text("each, \(MoneyFormatter.string(amount: price.amount, currencyCode: price.currency))")
                            .font(TempaniTheme.Fonts.body(12))
                            .foregroundStyle(TempaniTheme.muted)
                        Text(MoneyFormatter.string(amount: price.amount, currencyCode: price.currency))
                            .font(TempaniTheme.Fonts.body(18, weight: .bold))
                            .foregroundStyle(TempaniTheme.ink)
                    }
                }
            }
            .buttonStyle(.plain)

            HStack {
                Spacer()
                CircularAddButton(action: onAdd)
            }
        }
    }
}

struct CategoryChipRow: View {
    let categories: [(id: String?, title: String)]
    @Binding var selectedId: String?
    var onChange: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                ForEach(categories, id: \.title) { item in
                    Button {
                        selectedId = item.id
                        onChange()
                    } label: {
                        VStack(spacing: 6) {
                            Text(item.title)
                                .font(TempaniTheme.Fonts.body(14, weight: selectedId == item.id ? .semibold : .regular))
                                .foregroundStyle(selectedId == item.id ? TempaniTheme.ink : TempaniTheme.muted)
                            Capsule()
                                .fill(selectedId == item.id ? TempaniTheme.accent : .clear)
                                .frame(height: 2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    var systemImage: String = "tray"
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(TempaniTheme.muted)
            Text(title)
                .font(TempaniTheme.Fonts.display(28))
                .foregroundStyle(TempaniTheme.ink)
            Text(message)
                .font(TempaniTheme.Fonts.body(14))
                .foregroundStyle(TempaniTheme.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if let actionTitle, let action {
                TempaniButton(title: actionTitle, style: .secondary, action: action)
                    .padding(.horizontal, 48)
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorBanner: View {
    let message: String
    var retry: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(TempaniTheme.accent)
            Text(message)
                .font(TempaniTheme.Fonts.body(13))
                .foregroundStyle(TempaniTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retry {
                Button("Retry", action: retry)
                    .font(TempaniTheme.Fonts.body(13, weight: .semibold))
                    .foregroundStyle(TempaniTheme.accent)
            }
        }
        .padding(14)
        .background(TempaniTheme.blush)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 20)
    }
}

struct BasketToast: View {
    var onOpen: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "checkmark")
                .font(.system(size: 14, weight: .bold))
            Text("Added basket")
                .font(TempaniTheme.Fonts.body(14, weight: .medium))
            Spacer()
            Button(action: onOpen) {
                HStack(spacing: 4) {
                    Text("Open basket")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                }
                .font(TempaniTheme.Fonts.body(14, weight: .medium))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(TempaniTheme.accent)
        .clipShape(Capsule())
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.15), radius: 16, y: 8)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

struct LoadingOverlay: View {
    var body: some View {
        ProgressView()
            .tint(TempaniTheme.accent)
            .scaleEffect(1.2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TempaniTheme.bg.opacity(0.7))
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(TempaniTheme.Fonts.display(32))
                .foregroundStyle(TempaniTheme.ink)
            if let subtitle {
                Text(subtitle)
                    .font(TempaniTheme.Fonts.body(14))
                    .foregroundStyle(TempaniTheme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

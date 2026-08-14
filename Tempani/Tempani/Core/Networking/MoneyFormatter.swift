import Foundation

enum MoneyFormatter {
    static func string(amount: Double?, currencyCode: String?, locale: Locale = Locale(identifier: "en_GB")) -> String {
        guard let amount else { return "—" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = (currencyCode ?? "eur").uppercased()
        formatter.locale = locale
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }

    static func string(amount: FlexibleAmount?, currencyCode: String?) -> String {
        string(amount: amount?.value, currencyCode: currencyCode)
    }
}

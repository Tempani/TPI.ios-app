import Foundation

enum APIError: LocalizedError, Equatable {
    case noInternet
    case timeout
    case unauthorized
    case forbidden
    case notFound
    case server(status: Int, message: String?)
    case decoding(String)
    case encoding(String)
    case invalidConfiguration(String)
    case invalidResponse
    case productUnavailable
    case outOfStock
    case checkoutFailed(String)
    case paymentFailed(String)
    case paymentCancelled
    case emptyCart
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .noInternet:
            return "No internet connection. Check your network and try again."
        case .timeout:
            return "The request timed out. Please try again."
        case .unauthorized:
            return "Your session has expired. Please sign in again."
        case .forbidden:
            return "You don’t have permission to perform this action."
        case .notFound:
            return "We couldn’t find what you were looking for."
        case .server(_, let message):
            return message ?? "Something went wrong on our side. Please try again shortly."
        case .decoding:
            return "We received an unexpected response from the server."
        case .encoding:
            return "We couldn’t prepare that request. Please try again."
        case .invalidConfiguration(let message):
            return message
        case .invalidResponse:
            return "Invalid response from the Tempani API."
        case .productUnavailable:
            return "This product is currently unavailable."
        case .outOfStock:
            return "This item is out of stock."
        case .checkoutFailed(let message):
            return message
        case .paymentFailed(let message):
            return message
        case .paymentCancelled:
            return "Payment was cancelled."
        case .emptyCart:
            return "Your basket is empty."
        case .unknown(let message):
            return message
        }
    }

    static func map(statusCode: Int, message: String?) -> APIError {
        switch statusCode {
        case 401: return .unauthorized
        case 403: return .forbidden
        case 404: return .notFound
        case 408: return .timeout
        case 500...599: return .server(status: statusCode, message: message)
        default: return .server(status: statusCode, message: message)
        }
    }

    static func from(_ error: Error) -> APIError {
        if let api = error as? APIError { return api }
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain {
            switch ns.code {
            case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
                return .noInternet
            case NSURLErrorTimedOut:
                return .timeout
            default:
                break
            }
        }
        return .unknown(error.localizedDescription)
    }
}

import Foundation

struct AuthService {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    func login(email: String, password: String) async throws -> StoreCustomer {
        let response: AuthTokenResponse = try await client.request(
            method: "POST",
            path: "/auth/customer/emailpass",
            body: ["email": email, "password": password]
        )
        guard let token = response.token, response.location == nil else {
            throw APIError.unknown("Additional authentication steps are required.")
        }
        await client.setAuthToken(token)
        return try await retrieveCustomer()
    }

    func register(
        email: String,
        password: String,
        firstName: String?,
        lastName: String?
    ) async throws -> StoreCustomer {
        let reg: AuthTokenResponse = try await client.request(
            method: "POST",
            path: "/auth/customer/emailpass/register",
            body: ["email": email, "password": password]
        )
        guard let regToken = reg.token else {
            throw APIError.unknown("Unable to create an account.")
        }
        await client.setAuthToken(regToken)

        var payload: [String: String] = ["email": email]
        if let firstName, !firstName.isEmpty { payload["first_name"] = firstName }
        if let lastName, !lastName.isEmpty { payload["last_name"] = lastName }

        let _: CustomerResponse = try await client.request(
            method: "POST",
            path: "/store/customers",
            body: payload,
            authenticated: true
        )

        // Match WebFront: finalize with a full login token.
        return try await login(email: email, password: password)
    }

    func retrieveCustomer() async throws -> StoreCustomer {
        let response: CustomerResponse = try await client.request(
            method: "GET",
            path: "/store/customers/me",
            authenticated: true
        )
        return response.customer
    }

    func updateCustomer(firstName: String?, lastName: String?, phone: String?) async throws -> StoreCustomer {
        var body: [String: String] = [:]
        if let firstName { body["first_name"] = firstName }
        if let lastName { body["last_name"] = lastName }
        if let phone { body["phone"] = phone }
        let response: CustomerResponse = try await client.request(
            method: "POST",
            path: "/store/customers/me",
            body: body,
            authenticated: true
        )
        return response.customer
    }

    func logout() async {
        do {
            _ = try await client.requestData(method: "DELETE", path: "/auth/session", authenticated: true)
        } catch {
            // Client-side logout still clears credentials.
        }
        await client.setAuthToken(nil)
    }

    func restoreSession() async -> StoreCustomer? {
        guard await client.currentAuthToken() != nil else { return nil }
        do {
            return try await retrieveCustomer()
        } catch {
            await client.setAuthToken(nil)
            return nil
        }
    }

    func listAddresses() async throws -> [StoreAddress] {
        let response: AddressesResponse = try await client.request(
            method: "GET",
            path: "/store/customers/me/addresses",
            authenticated: true
        )
        return response.addresses
    }

    func createAddress(_ address: StoreAddress) async throws -> StoreAddress {
        let response: AddressResponse = try await client.request(
            method: "POST",
            path: "/store/customers/me/addresses",
            body: AddressPayload(from: address),
            authenticated: true
        )
        return response.address
    }

    func updateAddress(id: String, _ address: StoreAddress) async throws -> StoreAddress {
        let response: AddressResponse = try await client.request(
            method: "POST",
            path: "/store/customers/me/addresses/\(id)",
            body: AddressPayload(from: address),
            authenticated: true
        )
        return response.address
    }

    func deleteAddress(id: String) async throws {
        _ = try await client.requestData(
            method: "DELETE",
            path: "/store/customers/me/addresses/\(id)",
            authenticated: true
        )
    }
}

private struct AddressPayload: Encodable {
    let first_name: String?
    let last_name: String?
    let address_1: String?
    let address_2: String?
    let city: String?
    let postal_code: String?
    let country_code: String?
    let phone: String?
    let company: String?
    let province: String?

    init(from address: StoreAddress) {
        first_name = address.firstName
        last_name = address.lastName
        address_1 = address.address1
        address_2 = address.address2
        city = address.city
        postal_code = address.postalCode
        country_code = address.countryCode
        phone = address.phone
        company = address.company
        province = address.province
    }
}

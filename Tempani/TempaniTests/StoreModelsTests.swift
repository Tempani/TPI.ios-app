import XCTest
@testable import Tempani

final class StoreModelsTests: XCTestCase {
    func testProductDecodingWithCalculatedPrice() throws {
        let json = """
        {
          "products": [
            {
              "id": "prod_1",
              "title": "Tempani Estate Cabernet",
              "handle": "tempani-estate-cabernet",
              "status": "published",
              "thumbnail": "https://example.com/a.jpg",
              "variants": [
                {
                  "id": "variant_1",
                  "title": "750ml",
                  "calculated_price": {
                    "calculated_amount": 48.0,
                    "currency_code": "eur"
                  }
                }
              ],
              "categories": [
                { "id": "pcat_1", "name": "Red Wine", "handle": "red-wine" }
              ]
            }
          ],
          "count": 1
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ProductsResponse.self, from: json)
        XCTAssertEqual(decoded.products.count, 1)
        XCTAssertEqual(decoded.products[0].lowestPrice?.amount, 48)
        XCTAssertEqual(decoded.products[0].lowestPrice?.currency, "eur")
        XCTAssertTrue(decoded.products[0].isPublished)
    }

    func testPaymentSessionRedirectURLExtraction() throws {
        let json = """
        {
          "id": "payses_1",
          "provider_id": "pp_mollie-ideal_mollie",
          "data": {
            "checkout_url": "https://www.mollie.com/checkout/test"
          }
        }
        """.data(using: .utf8)!
        let session = try JSONDecoder().decode(StorePaymentSession.self, from: json)
        XCTAssertEqual(session.redirectURL?.absoluteString, "https://www.mollie.com/checkout/test")
    }

    func testAPIErrorMapping() {
        XCTAssertEqual(APIError.map(statusCode: 401, message: nil), .unauthorized)
        XCTAssertEqual(APIError.outOfStock.localizedDescription, "This item is out of stock.")
    }

    func testMoneyFormatter() {
        let text = MoneyFormatter.string(amount: 12.5, currencyCode: "eur")
        XCTAssertTrue(text.contains("12"))
    }
}

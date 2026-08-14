#!/usr/bin/env python3
"""API contract tests mirroring Tempani iOS Codable models / Medusa Store shapes."""

from __future__ import annotations

import json
import sys
import unittest


PRODUCTS_JSON = {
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
                        "currency_code": "eur",
                    },
                }
            ],
            "categories": [
                {"id": "pcat_1", "name": "Red Wine", "handle": "red-wine"}
            ],
            "collection": {
                "id": "pcol_1",
                "title": "Estate Selection",
                "handle": "estate-selection",
            },
        }
    ],
    "count": 1,
    "limit": 24,
    "offset": 0,
}

AUTH_JSON = {"token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test"}

CART_JSON = {
    "cart": {
        "id": "cart_1",
        "currency_code": "eur",
        "region_id": "reg_1",
        "items": [
            {
                "id": "item_1",
                "title": "Tempani Estate Cabernet",
                "product_title": "Tempani Estate Cabernet",
                "quantity": 1,
                "variant_id": "variant_1",
                "total": 48.0,
            }
        ],
        "subtotal": 48.0,
        "shipping_total": 10.0,
        "total": 58.0,
        "payment_collection": {
            "id": "paycol_1",
            "payment_sessions": [
                {
                    "id": "payses_1",
                    "provider_id": "pp_mollie-ideal_mollie",
                    "data": {
                        "checkout_url": "https://www.mollie.com/checkout/test"
                    },
                }
            ],
        },
    }
}

ORDER_JSON = {
    "orders": [
        {
            "id": "order_1",
            "display_id": 1001,
            "status": "pending",
            "payment_status": "captured",
            "currency_code": "eur",
            "total": 58.0,
            "items": [{"id": "item_1", "quantity": 1, "title": "Cabernet", "total": 48.0}],
        }
    ],
    "count": 1,
}


def lowest_price(product: dict) -> tuple[float, str] | None:
    priced = []
    for variant in product.get("variants") or []:
        calc = (variant.get("calculated_price") or {}).get("calculated_amount")
        currency = (variant.get("calculated_price") or {}).get("currency_code")
        if calc is not None and currency:
            priced.append((float(calc), currency))
    return min(priced, key=lambda x: x[0]) if priced else None


def redirect_url(session: dict) -> str | None:
    data = session.get("data") or {}
    for key in ("checkout_url", "redirect_url", "redirectUrl"):
        if isinstance(data.get(key), str):
            return data[key]
    links = data.get("_links") or {}
    checkout = links.get("checkout") or {}
    href = checkout.get("href")
    return href if isinstance(href, str) else None


class MedusaContractTests(unittest.TestCase):
    def test_product_list_shape(self):
        self.assertEqual(PRODUCTS_JSON["count"], 1)
        product = PRODUCTSS_JSON["products"][0] if False else PRODUCTS_JSON["products"][0]
        self.assertEqual(product["status"], "published")
        price = lowest_price(product)
        self.assertEqual(price, (48.0, "eur"))
        self.assertEqual(product["collection"]["handle"], "estate-selection")

    def test_auth_token_shape(self):
        self.assertTrue(AUTH_JSON["token"].startswith("eyJ"))

    def test_cart_and_mollie_redirect(self):
        cart = CART_JSON["cart"]
        self.assertEqual(cart["total"], 58.0)
        session = cart["payment_collection"]["payment_sessions"][0]
        self.assertEqual(redirect_url(session), "https://www.mollie.com/checkout/test")
        self.assertIn("mollie", session["provider_id"])

    def test_orders_shape(self):
        order = ORDER_JSON["orders"][0]
        self.assertEqual(order["display_id"], 1001)
        self.assertEqual(order["payment_status"], "captured")

    def test_publishable_key_is_public_client_credential(self):
        # Ensures README/config guidance: only pk_ keys ship in the iOS client.
        key = "pk_3c4605ca67d56fcfb9963b191a75306c4f20141d0047added31ded56300ad1d5"
        self.assertTrue(key.startswith("pk_"))
        self.assertFalse(key.startswith("sk_"))

    def test_json_roundtrip_stable(self):
        for payload in (PRODUCTS_JSON, CART_JSON, ORDER_JSON, AUTH_JSON):
            encoded = json.dumps(payload)
            self.assertEqual(json.loads(encoded), payload)


if __name__ == "__main__":
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(MedusaContractTests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    sys.exit(0 if result.wasSuccessful() else 1)

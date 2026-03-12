// KeychainServiceTests.swift
// SR-10 — Testing & QA (SR-56)
// SR-8 — Data & Security (SR-50)

import XCTest
@testable import SafeReturn

final class KeychainServiceTests: XCTestCase {

    private let keychain = KeychainService.shared

    override func tearDown() {
        super.tearDown()
        keychain.deleteAll()
    }

    func testStoreAndRetrieve() {
        keychain.store(value: "test-api-key-123", key: .googleMapsAPIKey)
        XCTAssertEqual(keychain.retrieve(key: .googleMapsAPIKey), "test-api-key-123")
    }

    func testOverwrite() {
        keychain.store(value: "first", key: .twilioAccountSID)
        keychain.store(value: "second", key: .twilioAccountSID)
        XCTAssertEqual(keychain.retrieve(key: .twilioAccountSID), "second")
    }

    func testDelete() {
        keychain.store(value: "to-delete", key: .adminPIN)
        keychain.delete(key: .adminPIN)
        XCTAssertNil(keychain.retrieve(key: .adminPIN))
    }

    func testDeleteAll() {
        keychain.store(value: "sid", key: .twilioAccountSID)
        keychain.store(value: "token", key: .twilioAuthToken)
        keychain.deleteAll()
        XCTAssertNil(keychain.retrieve(key: .twilioAccountSID))
        XCTAssertNil(keychain.retrieve(key: .twilioAuthToken))
    }

    func testMissingKeyReturnsNil() {
        XCTAssertNil(keychain.retrieve(key: .googleMapsAPIKey))
    }
}

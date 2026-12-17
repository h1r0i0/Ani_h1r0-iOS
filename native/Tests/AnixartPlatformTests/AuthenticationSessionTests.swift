import Foundation
import XCTest
@testable import AnixartPlatform

private final class TestStorage: SessionStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var data: Data?
    func read() throws -> Data? { lock.lock(); defer { lock.unlock() }; return data }
    func write(_ value: Data) throws { lock.lock(); defer { lock.unlock() }; data = value }
    func clear() throws { lock.lock(); defer { lock.unlock() }; data = nil }
}
private func response(_ text: String) throws -> LoginResponse {
    try JSONDecoder().decode(LoginResponse.self, from: Data(text.utf8))
}
private let good = #"{"code":0,"profile":{"id":42,"login":"fixture"},"profileToken":{"token":"test-only"}}"#

private actor LoginGate {
    private var continuation: CheckedContinuation<LoginResponse, Never>?
    func wait() async -> LoginResponse {
        await withCheckedContinuation { continuation = $0 }
    }
    func started() -> Bool { continuation != nil }
    func finish(_ response: LoginResponse) { continuation?.resume(returning: response); continuation = nil }
}

final class AuthenticationSessionTests: XCTestCase {
    func testResponseFailureDoesNotAcceptToken() throws {
        let denied = try response(#"{"code":3,"profile":{"id":42,"login":"fixture"},"profileToken":{"token":"stale"}}"#)
        XCTAssertThrowsError(try denied.authenticatedSession()) {
            XCTAssertEqual($0 as? AuthenticationError, .rejected(3))
        }
        XCTAssertThrowsError(try response(#"{"code":0}"#).authenticatedSession())
        XCTAssertThrowsError(try response(#"{"code":0,"profile":{"id":42,"login":"fixture"},"profileToken":{"token":""}}"#).authenticatedSession())
    }
    func testSignInRestoreAndLogout() async throws {
        let store = TestStorage()
        let client = AuthenticationSession(storage: store) { _ in try response(good) }
        let signed = try await client.signIn(login: "fixture", password: "example")
        XCTAssertEqual(signed.profileID, 42)
        XCTAssertNotNil(try store.read())
        let restored = try await client.restore()
        XCTAssertEqual(restored, signed)
        try await client.signOut()
        XCTAssertNil(try store.read())
        let current = await client.current()
        XCTAssertNil(current)
    }
    func testCorruptSessionRemoved() async throws {
        let store = TestStorage()
        try store.write(Data("bad".utf8))
        let client = AuthenticationSession(storage: store) { _ in try response(good) }
        do { _ = try await client.restore(); XCTFail("Unexpected successful restore") }
        catch { XCTAssertEqual(error as? AuthenticationError, .invalidStoredSession) }
        XCTAssertNil(try store.read())
    }
    func testLogoutInvalidatesInFlightSignIn() async throws {
        let store = TestStorage()
        let gate = LoginGate()
        let client = AuthenticationSession(storage: store) { _ in await gate.wait() }
        let task = Task { try await client.signIn(login: "fixture", password: "example") }
        for _ in 0..<100 {
            if await gate.started() { break }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        let ready = await gate.started()
        XCTAssertTrue(ready)
        guard ready else { task.cancel(); return }
        try await client.signOut()
        await gate.finish(try response(good))
        do { _ = try await task.value; XCTFail("Late sign-in must not restore the session") }
        catch { XCTAssertEqual(error as? AuthenticationError, .cancelled) }
        XCTAssertNil(try store.read())
        let current = await client.current()
        XCTAssertNil(current)
    }
}

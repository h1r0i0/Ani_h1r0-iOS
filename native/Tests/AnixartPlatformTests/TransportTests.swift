import XCTest
@testable import AnixartPlatform
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

final class TransportTests: XCTestCase {
    func testRejectsInsecureOrCredentialOrigin() {
        for raw in ["http://example.com", "https://user:password@example.com", "https://example.com/?secret=1", "https://example.com/#fragment"] {
            XCTAssertThrowsError(try RequestFactory(base: URL(string: raw)!))
        }
    }
    func testRejectsRouteTraversal() throws {
        let f = try RequestFactory(base: URL(string: "https://example.com/api/")!)
        for path in ["../auth", "a/../b", "//example.com", "https://example.com", "a/%2e%2e", "a?token=x", "a//b"] {
            XCTAssertThrowsError(try f.make(Endpoint(.get, path: path)))
        }
    }
    func testQueryAndBasePath() throws {
        let f = try RequestFactory(base: URL(string: "https://example.com/api/")!)
        let request = try f.make(Endpoint(.get, path: "search/0", query: [URLQueryItem(name: "query", value: "Аниме & 1")]))
        let parts = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
        XCTAssertEqual(parts.path, "/api/search/0")
        XCTAssertEqual(parts.queryItems?.first?.value, "Аниме & 1")
        XCTAssertEqual(request.httpMethod, "GET")
    }
    func testBodyAndContentType() throws {
        let f = try RequestFactory(base: URL(string: "https://example.com")!)
        let body = Data("{}".utf8)
        let request = try f.make(Endpoint(.post, path: "login", body: body, contentType: "application/json"))
        XCTAssertEqual(request.httpBody, body)
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }
}

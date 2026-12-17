import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum TransportError: Error, Equatable {
    case invalidOrigin, invalidRoute, invalidResponse, httpStatus(Int), tooLarge
}

public struct Endpoint: Sendable {
    public enum Method: String, Sendable { case get = "GET", post = "POST", put = "PUT", patch = "PATCH", delete = "DELETE" }
    public let method: Method
    public let path: String
    public let query: [URLQueryItem]
    public let body: Data?
    public let contentType: String?
    public let apiVersion: String?
    public init(_ method: Method, path: String, query: [URLQueryItem] = [], body: Data? = nil, contentType: String? = nil, apiVersion: String? = nil) {
        self.method = method
        self.path = path
        self.query = query
        self.body = body
        self.contentType = contentType
        self.apiVersion = apiVersion
    }
}

public struct RequestFactory: Sendable {
    public let base: URL
    public init(base: URL) throws {
        guard let parts = URLComponents(url: base, resolvingAgainstBaseURL: false),
              parts.scheme == "https", let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil else {
            throw TransportError.invalidOrigin
        }
        self.base = base
    }
    public func make(_ endpoint: Endpoint) throws -> URLRequest {
        let segments = endpoint.path.split(separator: "/", omittingEmptySubsequences: false)
        guard !segments.isEmpty, segments.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." &&
            $0.utf8.allSatisfy { (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0) || [45, 46, 95, 126].contains($0) }
        }) else { throw TransportError.invalidRoute }
        let path = segments.reduce(base) { $0.appendingPathComponent(String($1)) }
        guard var parts = URLComponents(url: path, resolvingAgainstBaseURL: false) else { throw TransportError.invalidRoute }
        if !endpoint.query.isEmpty { parts.queryItems = endpoint.query }
        guard let url = parts.url else { throw TransportError.invalidRoute }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = endpoint.body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let contentType = endpoint.contentType { request.setValue(contentType, forHTTPHeaderField: "Content-Type") }
        if let version = endpoint.apiVersion { request.setValue(version, forHTTPHeaderField: "Api-Version") }
        return request
    }
}

private final class NoRedirect: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

public final class HTTPTransport: @unchecked Sendable {
    private let factory: RequestFactory
    private let session: URLSession
    public init(base: URL) throws {
        factory = try RequestFactory(base: base)
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
    }
    public func send<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T {
        let request = try factory.make(endpoint)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw TransportError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw TransportError.httpStatus(http.statusCode) }
        guard data.count <= 16 * 1024 * 1024 else { throw TransportError.tooLarge }
        return try JSONDecoder().decode(type, from: data)
    }
    deinit { session.invalidateAndCancel() }
}

import Foundation

/// API origin present twice in the original APK's decompiled Java strings:
/// GitHub Actions 50184726783. Confirmed by two public unofficial references.
/// A live server integration test is still required.
public enum OriginalOrigin {
    public static let host = "api-s.anixsekai.com"
    public static func makeTransport() throws -> HTTPTransport {
        guard let url=URL(string:"https://"+host) else { throw TransportError.invalidOrigin }
        return try HTTPTransport(base:url)
    }
}

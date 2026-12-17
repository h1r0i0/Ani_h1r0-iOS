import Foundation

/// Route names and parameter keys observed in the official 10.5 APK.
/// No base URL or authentication response semantics are inferred.
public enum OriginalRoutes {
    public enum Invalid: Error { case identifier, session }
    private static func id(_ value: Int64) throws -> String {
        guard value > 0 else { throw Invalid.identifier }
        return String(value)
    }
    private static func page(_ value: Int) throws -> String {
        guard value >= 0 else { throw Invalid.identifier }
        return String(value)
    }
    private static func auth(_ token: String) throws -> [URLQueryItem] {
        guard !token.isEmpty else { throw Invalid.session }
        return [URLQueryItem(name: "token", value: token)]
    }
    public static func profile(token: String) throws -> Endpoint {
        try Endpoint(.get, path: "profile/info", query: auth(token))
    }
    public static func release(_ releaseID: Int64, extended: Bool, token: String) throws -> Endpoint {
        try Endpoint(.get, path: "release/\(id(releaseID))", query: auth(token) + [
            URLQueryItem(name: "extended_mode", value: extended ? "true" : "false")
        ])
    }
    public static func episodeTypes(releaseID: Int64, token: String) throws -> Endpoint {
        try Endpoint(.get, path: "episode/\(id(releaseID))", query: auth(token))
    }
    public static func episodeSources(releaseID: Int64, typeID: Int64) throws -> Endpoint {
        try Endpoint(.get, path: "episode/\(id(releaseID))/\(id(typeID))")
    }
    public static func episodes(releaseID: Int64, typeID: Int64, sourceID: Int64, sort: Int, token: String) throws -> Endpoint {
        try Endpoint(.get, path: "episode/\(id(releaseID))/\(id(typeID))/\(id(sourceID))", query: auth(token) + [
            URLQueryItem(name: "sort", value: String(sort))
        ])
    }
    public static func favorites(page pageIndex: Int, filterAnnounce: Bool, sort: Int, token: String) throws -> Endpoint {
        try Endpoint(.get, path: "favorite/all/\(page(pageIndex))", query: auth(token) + [
            URLQueryItem(name: "filter_announce", value: filterAnnounce ? "true" : "false"),
            URLQueryItem(name: "sort", value: String(sort))
        ])
    }
}

import Foundation

public struct VoiceType: Decodable, Identifiable, Sendable, Equatable {
    public let id: Int64
    public let name: String
    public let workers: String?
}
public struct EpisodeSource: Decodable, Identifiable, Sendable, Equatable {
    public let id: Int64
    public let name: String
    public let quality: Int?
}
public struct AnimeEpisode: Decodable, Identifiable, Sendable, Equatable {
    public let position: Int
    public let name: String
    public let url: String?
    public let iframe: Bool?
    public let isWatched: Bool?
    public var id: Int { position }
    enum CodingKeys: String, CodingKey {
        case position,name,url,iframe
        case isWatched="is_watched"
    }
    /// Returns only a directly playable HTTPS resource. Web embeds are not direct media.
    /// No extraction, DRM bypass, or third-party stream resolver is attempted.
    public var directMediaURL: URL? {
        guard iframe != true, let url, let u=URL(string:url),
            u.scheme=="https",u.host != nil,u.user==nil,u.password==nil,
            ["m3u8","mp4","mov","m4v"].contains(u.pathExtension.lowercased()) else { return nil }
        return u
    }
}
public enum EpisodeSort: Int, Sendable { case ascending=1,descending=2 }
public enum EpisodeError: Error, Equatable { case server(Int), missingContent, invalidPosition, unavailableMedia }
public struct EpisodeTypesResponse: Decodable, Sendable {
    public let code:Int
    public let types:[VoiceType]?
    public func values() throws -> [VoiceType] {
        guard code==0 else { throw EpisodeError.server(code) }
        guard let types else { throw EpisodeError.missingContent }
        return types
    }
}
public struct EpisodeSourcesResponse: Decodable, Sendable {
    public let code:Int
    public let sources:[EpisodeSource]?
    public func values() throws -> [EpisodeSource] {
        guard code==0 else { throw EpisodeError.server(code) }
        guard let sources else { throw EpisodeError.missingContent }
        return sources
    }
}
public struct EpisodesResponse: Decodable, Sendable {
    public let code:Int
    public let episodes:[AnimeEpisode]?
    public func values() throws -> [AnimeEpisode] {
        guard code==0 else { throw EpisodeError.server(code) }
        guard let episodes else { throw EpisodeError.missingContent }
        return episodes
    }
}
public struct EpisodeTargetResponse: Decodable, Sendable {
    public let code:Int
    public let episode:AnimeEpisode?
    public func value() throws -> AnimeEpisode {
        guard code==0 else { throw EpisodeError.server(code) }
        guard let episode else { throw EpisodeError.missingContent }
        return episode
    }
}
public struct ActionResponse: Decodable, Sendable {
    public let code:Int
    public func verify() throws { guard code==0 else { throw EpisodeError.server(code) } }
}
public enum EpisodeRoutes {
    public static func target(release:Int64,source:Int64,position:Int) throws -> Endpoint {
        guard release>0,source>0,position>=0 else { throw EpisodeError.invalidPosition }
        return Endpoint(.get,path:"episode/target/\(release)/\(source)/\(position)")
    }
    public static func watched(release:Int64,source:Int64,position:Int,watched:Bool,token:String) throws -> Endpoint {
        guard release>0,source>0,position>=0 else { throw EpisodeError.invalidPosition }
        guard !token.isEmpty else { throw OriginalRoutes.Invalid.session }
        return Endpoint(.post,path:"episode/\(watched ? "watch":"unwatch")/\(release)/\(source)/\(position)",
            query:[URLQueryItem(name:"token",value:token)])
    }
}
public struct EpisodeService: Sendable {
    public let transport:HTTPTransport
    public init(transport:HTTPTransport) { self.transport=transport }
    public func types(release:Int64,token:String) async throws -> [VoiceType] {
        try await transport.send(OriginalRoutes.episodeTypes(releaseID:release,token:token),as:EpisodeTypesResponse.self).values()
    }
    public func sources(release:Int64,type:Int64) async throws -> [EpisodeSource] {
        try await transport.send(OriginalRoutes.episodeSources(releaseID:release,typeID:type),as:EpisodeSourcesResponse.self).values()
    }
    public func episodes(release:Int64,type:Int64,source:Int64,sort:EpisodeSort,token:String) async throws -> [AnimeEpisode] {
        try await transport.send(OriginalRoutes.episodes(releaseID:release,typeID:type,sourceID:source,sort:sort.rawValue,token:token),as:EpisodesResponse.self).values()
    }
    public func target(release:Int64,source:Int64,position:Int) async throws -> AnimeEpisode {
        try await transport.send(EpisodeRoutes.target(release:release,source:source,position:position),as:EpisodeTargetResponse.self).value()
    }
    /// Invoke only after a user explicitly changes watched status.
    public func setWatched(release:Int64,source:Int64,position:Int,watched:Bool,token:String) async throws {
        try await transport.send(EpisodeRoutes.watched(release:release,source:source,position:position,watched:watched,token:token),as:ActionResponse.self).verify()
    }
}

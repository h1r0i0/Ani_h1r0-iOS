import Foundation

public enum CatalogError: Error, Equatable {
    case server(Int), missingContent, invalidPage, invalidQuery, invalidSort
}
public struct AnimeRelease: Decodable, Identifiable, Sendable, Equatable {
    public let id: Int64
    public let titleRU: String?
    public let titleOriginal: String?
    public let titleAlt: String?
    public let poster: String?
    public let image: String?
    public let year: String?
    public let genres: String?
    public let studio: String?
    public let description: String?
    public let episodesReleased: Int?
    public let episodesTotal: Int?
    public let isPlayDisabled: Bool?
    public var title: String {
        [titleRU,titleOriginal,titleAlt].compactMap { $0 }.first { !$0.isEmpty } ?? "Без названия"
    }
    public var posterURL: URL? {
        for value in [poster,image].compactMap({ $0 }) {
            if let u = URL(string: value), u.scheme == "https", u.host != nil, u.user == nil, u.password == nil { return u }
        }
        return nil
    }
    enum CodingKeys: String, CodingKey {
        case id, poster, image, year, genres, studio, description
        case titleRU = "title_ru", titleOriginal = "title_original", titleAlt = "title_alt"
        case episodesReleased = "episodes_released", episodesTotal = "episodes_total", isPlayDisabled = "is_play_disabled"
    }
}

public struct ReleasePage: Decodable, Sendable {
    public let code: Int
    public let content: [AnimeRelease]?
    public let releases: [AnimeRelease]?
    public let currentPage: Int?
    public let totalPageCount: Int?
    public let totalCount: Int?
    enum CodingKeys: String, CodingKey {
        case code, content, releases
        case currentPage = "current_page", totalPageCount = "total_page_count", totalCount = "total_count"
    }
    public func items() throws -> [AnimeRelease] {
        guard code == 0 else { throw CatalogError.server(code) }
        guard let result = releases ?? content else { throw CatalogError.missingContent }
        return result
    }
    public func hasMore(requestedPage: Int) throws -> Bool {
        let values = try items()
        guard !values.isEmpty else { return false }
        if let currentPage, currentPage != requestedPage { throw CatalogError.invalidPage }
        if let totalPageCount { return requestedPage + 1 < totalPageCount }
        return true
    }
}
public struct ReleaseDetail: Decodable, Sendable {
    public let code: Int
    public let release: AnimeRelease?
    public func value() throws -> AnimeRelease {
        guard code == 0 else { throw CatalogError.server(code) }
        guard let release else { throw CatalogError.missingContent }
        return release
    }
}
public enum CatalogTab: String, CaseIterable, Sendable {
    case latest, anime, donghua, completed, ongoing, announced, films, ova
    public var title: String {
        switch self {
        case .latest: return "Последние"
        case .anime: return "Аниме"
        case .donghua: return "Дунхуа"
        case .completed: return "Завершённые"
        case .ongoing: return "Онгоинги"
        case .announced: return "Анонсы"
        case .films: return "Фильмы"
        case .ova: return "OVA"
        }
    }
}
public enum CatalogSearchBy: Int, CaseIterable, Sendable { case title = 0, studio, director, author, genre }
public enum AnnounceFilter: Int, Sendable { case include = 0, only = 1, exclude = 2 }
public enum CatalogQuery: Equatable, Sendable {
    case tab(CatalogTab)
    case search(String, CatalogSearchBy)
    case favorites(AnnounceFilter, Int)
    case history
    case historySearch(String)
}
public enum CatalogRoutes {
    struct Filter: Encodable {
        var country: String?
        var status_id: Int?
        var category_id: Int?
    }
    struct Search: Encodable { let query: String; let searchBy: Int }
    public static func endpoint(_ query: CatalogQuery, page: Int, token: String) throws -> Endpoint {
        guard page >= 0 else { throw CatalogError.invalidPage }
        guard !token.isEmpty else { throw OriginalRoutes.Invalid.session }
        let auth = [URLQueryItem(name:"token",value:token)]
        switch query {
        case .tab(let tab):
            var filter = Filter()
            switch tab {
            case .latest: break
            case .anime: filter.country = "Япония"
            case .donghua: filter.country = "Китай"
            case .completed: filter.status_id = 1
            case .ongoing: filter.status_id = 2
            case .announced: filter.status_id = 3
            case .films: filter.category_id = 2
            case .ova: filter.category_id = 3
            }
            return Endpoint(.post,path:"filter/\(page)",query:auth+[URLQueryItem(name:"extended_mode",value:"true")],
                body:try JSONEncoder().encode(filter),contentType:"application/json")
        case .search(let text, let by):
            guard !text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { throw CatalogError.invalidQuery }
            return Endpoint(.post,path:"search/releases/\(page)",query:auth,
                body:try JSONEncoder().encode(Search(query:text,searchBy:by.rawValue)),contentType:"application/json",apiVersion:"v2")
        case .favorites(let filter, let sort):
            guard (1...6).contains(sort) else { throw CatalogError.invalidSort }
            return Endpoint(.get,path:"favorite/all/\(page)",query:auth+[
                URLQueryItem(name:"filter_announce",value:String(filter.rawValue)),URLQueryItem(name:"sort",value:String(sort))])
        case .history:
            return Endpoint(.get,path:"history/\(page)",query:auth)
        case .historySearch(let text):
            return Endpoint(.post,path:"search/history/\(page)",query:auth,
                body:try JSONEncoder().encode(Search(query:text,searchBy:0)),contentType:"application/json")
        }
    }
}
public struct CatalogService: Sendable {
    public let transport: HTTPTransport
    public init(transport: HTTPTransport) { self.transport=transport }
    public func page(_ query: CatalogQuery, index: Int, token: String) async throws -> ReleasePage {
        try await transport.send(CatalogRoutes.endpoint(query,page:index,token:token),as:ReleasePage.self)
    }
    public func detail(id: Int64, token: String) async throws -> AnimeRelease {
        let r = try await transport.send(OriginalRoutes.release(id,extended:true,token:token),as:ReleaseDetail.self)
        return try r.value()
    }
}

/// Independent of UI; discards stale results when a search or tab changes.
public actor CatalogPager {
    public struct Snapshot: Sendable, Equatable {
        public let items: [AnimeRelease]
        public let loading: Bool
        public let hasMore: Bool
    }
    public typealias Loader = @Sendable (CatalogQuery,Int) async throws -> ReleasePage
    private let load: Loader
    private var query: CatalogQuery
    private var generation: UInt64=0
    private var next=0
    private var busy=false
    private var more=true
    private var items:[AnimeRelease]=[]
    private var seen=Set<Int64>()
    public init(query: CatalogQuery, load: @escaping Loader) { self.query=query; self.load=load }
    public func reset(to query: CatalogQuery) {
        generation &+= 1
        self.query=query; next=0; busy=false; more=true; items=[]; seen=[]
    }
    public func snapshot() -> Snapshot { Snapshot(items:items,loading:busy,hasMore:more) }
    public func nextPage() async throws -> Snapshot {
        guard !busy,more else { return snapshot() }
        busy=true
        let ticket=generation, page=next, request=query
        defer { if generation == ticket { busy=false } }
        let response=try await load(request,page)
        guard generation==ticket,!Task.isCancelled else { throw CancellationError() }
        let values=try response.items()
        let remaining=try response.hasMore(requestedPage:page)
        let fresh=values.filter { seen.insert($0.id).inserted }
        items.append(contentsOf:fresh)
        next+=1
        more=remaining && !fresh.isEmpty
        busy=false
        return snapshot()
    }
}

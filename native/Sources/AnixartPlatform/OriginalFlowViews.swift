#if os(iOS)
import SwiftUI

/// Working native components for integration tests. Their final visual style
/// is deliberately not accepted until the corresponding original screen is measured.
public struct EmailSignInView: View {
    private let authenticate: (String,String) async throws -> Void
    @State private var login=""
    @State private var password=""
    @State private var busy=false
    @State private var errorText: String?
    public init(authenticate: @escaping (String,String) async throws -> Void) { self.authenticate=authenticate }
    public var body:some View {
        Form {
            TextField("Почта или никнейм",text:$login)
                .textContentType(.username).textInputAutocapitalization(.never).autocorrectionDisabled()
            SecureField("Пароль",text:$password).textContentType(.password)
            if let errorText { Text(errorText).foregroundStyle(.red) }
            Button("Войти") {
                guard !busy else { return }
                busy=true; errorText=nil
                let submitted=password
                password=""
                Task { @MainActor in
                    defer { busy=false }
                    do { try await authenticate(login,submitted) }
                    catch { errorText = "Не удалось войти. Проверьте данные или подключение." }
                }
            }.disabled(busy || login.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || password.isEmpty)
            if busy { ProgressView() }
        }
        .navigationTitle("Вход")
        .onDisappear { password="" }
    }
}

@MainActor
public struct CatalogFlowView: View {
    private let service:CatalogService
    private let episodes:EpisodeService
    private let token:String
    private let libraryMode:Bool
    @State private var tab:CatalogTab = .latest
    @State private var search=""
    @State private var active:CatalogQuery = .tab(.latest)
    @State private var pager:CatalogPager
    @State private var items:[AnimeRelease]=[]
    @State private var busy=false
    @State private var more=true
    @State private var failed=false
    @State private var revision=UUID()
    public init(service:CatalogService,episodes:EpisodeService,token:String,libraryMode:Bool=false) {
        self.service=service; self.episodes=episodes; self.token=token; self.libraryMode=libraryMode
        let initial:CatalogQuery=libraryMode ? .favorites(.include,1) : .tab(.latest)
        _active=State(initialValue:initial)
        _pager=State(initialValue:CatalogPager(query:initial) { query,page in
            try await service.page(query,index:page,token:token)
        })
    }
    public var body:some View {
        VStack(spacing:0) {
            if libraryMode {
                HStack {
                    Button("Избранное") { search=""; change(.favorites(.include,1)) }.buttonStyle(.bordered)
                    Button("История") { search=""; change(.history) }.buttonStyle(.bordered)
                }.padding(.horizontal)
            } else {
            ScrollView(.horizontal,showsIndicators:false) {
                HStack {
                    ForEach(CatalogTab.allCases,id:\.self) { value in
                        Button(value.title) { tab=value; search=""; change(.tab(value)) }
                            .buttonStyle(.bordered).tint(tab==value ? .red : .secondary)
                    }
                }.padding(.horizontal)
            }
            }
            List {
                ForEach(items) { item in
                    NavigationLink {
                        ReleaseFlowView(release:item,catalog:service,episodes:episodes,token:token)
                    } label: { ReleaseRow(release:item) }
                }
                if failed { Button("Повторить загрузку") { load() } }
                else if busy { ProgressView() }
                else if more { Button("Загрузить ещё") { load() } }
                else if items.isEmpty { Text("Ничего не найдено") }
            }
            .refreshable { change(active) }
        }
        .navigationTitle(libraryMode ? "Закладки" : "Каталог")
        .searchable(text:$search,prompt:"Поиск")
        .onSubmit(of:.search) {
            let query=search.trimmingCharacters(in:.whitespacesAndNewlines)
            if libraryMode { change(query.isEmpty ? .history : .historySearch(query)) }
            else { change(query.isEmpty ? .tab(tab) : .search(query,.title)) }
        }
        .task { if items.isEmpty && !busy { load() } }
    }
    private func change(_ query:CatalogQuery) {
        active=query
        revision=UUID()
        let current=revision
        let replacement=CatalogPager(query:query) { [service,token] q,p in try await service.page(q,index:p,token:token) }
        pager=replacement
        items=[]; more=true; failed=false; busy=false
        guard current==revision else { return }
        load()
    }
    private func load() {
        guard !busy,more else { return }
        busy=true; failed=false
        let current=revision, currentPager=pager
        Task { @MainActor in
            defer { if revision==current { busy=false } }
            do {
                let result=try await currentPager.nextPage()
                guard revision==current else { return }
                items=result.items; more=result.hasMore
            } catch {
                if revision==current { failed=true }
            }
        }
    }
}

private struct ReleaseRow:View {
    let release:AnimeRelease
    var body:some View {
        HStack(alignment:.top,spacing:12) {
            AsyncImage(url:release.posterURL) { image in image.resizable().scaledToFill() }
            placeholder: { Rectangle().fill(Color.secondary.opacity(0.15)) }
                .frame(width:66,height:92).clipped().accessibilityHidden(true)
            VStack(alignment:.leading,spacing:5) {
                Text(release.title).font(.headline)
                if let year=release.year { Text(year).foregroundStyle(.secondary) }
                if let total=release.episodesTotal { Text("Серии: \(release.episodesReleased ?? 0)/\(total)").font(.caption) }
            }
        }
    }
}

@MainActor
private struct ReleaseFlowView:View {
    @State var release:AnimeRelease
    let catalog:CatalogService
    let episodes:EpisodeService
    let token:String
    @State private var types:[VoiceType]=[]
    @State private var failed=false
    @State private var loaded=false
    init(release:AnimeRelease,catalog:CatalogService,episodes:EpisodeService,token:String) {
        _release=State(initialValue:release); self.catalog=catalog; self.episodes=episodes; self.token=token
    }
    var body:some View {
        List {
            ReleaseRow(release:release)
            if let text=release.description,!text.isEmpty { Text(text) }
            if let genres=release.genres { Text(genres).foregroundStyle(.secondary) }
            if release.isPlayDisabled != true {
                Section("Озвучки") {
                    ForEach(types) { type in
                        NavigationLink(type.name) { SourceFlowView(release:release.id,type:type,service:episodes,token:token) }
                    }
                    if failed { Button("Повторить") { Task { await fetch() } } }
                    else if !loaded { ProgressView() }
                    else if types.isEmpty { Text("Нет доступных озвучек") }
                }
            }
        }
        .navigationTitle(release.title).navigationBarTitleDisplayMode(.inline)
        .task { await fetch() }
    }
    private func fetch() async {
        failed=false
        do {
            release=try await catalog.detail(id:release.id,token:token)
            if release.isPlayDisabled != true { types=try await episodes.types(release:release.id,token:token) }
            loaded=true
        } catch { failed=true }
    }
}

@MainActor
private struct SourceFlowView:View {
    let release:Int64
    let type:VoiceType
    let service:EpisodeService
    let token:String
    @State private var sources:[EpisodeSource]=[]
    @State private var failed=false
    @State private var loaded=false
    init(release:Int64,type:VoiceType,service:EpisodeService,token:String) {
        self.release=release; self.type=type; self.service=service; self.token=token
    }
    var body:some View {
        List {
            ForEach(sources) { source in
                NavigationLink(source.name) { EpisodeFlowView(release:release,type:type.id,source:source,service:service,token:token) }
            }
            if failed { Button("Повторить") { Task { await fetch() } } }
            else if !loaded { ProgressView() }
            else if sources.isEmpty { Text("Нет источников") }
        }.navigationTitle(type.name).task { await fetch() }
    }
    private func fetch() async {
        failed=false
        do { sources=try await service.sources(release:release,type:type.id); loaded=true }
        catch { failed=true }
    }
}

@MainActor
private struct EpisodeFlowView:View {
    let release:Int64
    let type:Int64
    let source:EpisodeSource
    let service:EpisodeService
    let token:String
    @State private var items:[AnimeEpisode]=[]
    @State private var failed=false
    @State private var loaded=false
    @State private var sort:EpisodeSort = .ascending
    init(release:Int64,type:Int64,source:EpisodeSource,service:EpisodeService,token:String) {
        self.release=release; self.type=type; self.source=source; self.service=service; self.token=token
    }
    var body:some View {
        List {
            Picker("Порядок",selection:$sort) {
                Text("По возрастанию").tag(EpisodeSort.ascending)
                Text("По убыванию").tag(EpisodeSort.descending)
            }
            ForEach(items) { episode in
                NavigationLink {
                    EpisodePlaybackFlow(release:release,source:source.id,episode:episode,service:service)
                } label: {
                    HStack {
                        Text(episode.name)
                        Spacer()
                        if episode.isWatched == true { Image(systemName:"checkmark").accessibilityLabel("Просмотрено") }
                    }
                }
            }
            if failed { Button("Повторить") { Task { await fetch(sort) } } }
            else if !loaded { ProgressView() }
            else if items.isEmpty { Text("Нет серий") }
        }.navigationTitle(source.name).task(id:sort) { await fetch(sort) }
    }
    private func fetch(_ requested:EpisodeSort) async {
        failed=false; loaded=false; items=[]
        do {
            let result=try await service.episodes(release:release,type:type,source:source.id,sort:requested,token:token)
            guard !Task.isCancelled,requested==sort else { return }
            items=result; loaded=true
        } catch { if !Task.isCancelled,requested==sort { failed=true } }
    }
}

@MainActor
private struct EpisodePlaybackFlow:View {
    let release:Int64
    let source:Int64
    let episode:AnimeEpisode
    let service:EpisodeService
    @State private var media:URL?
    @State private var failed=false
    @State private var loaded=false
    init(release:Int64,source:Int64,episode:AnimeEpisode,service:EpisodeService) {
        self.release=release; self.source=source; self.episode=episode; self.service=service
    }
    var body:some View {
        Group {
            if let media { NativePlaybackView(url:media) }
            else if failed { Text("Источник недоступен").padding() }
            else if loaded { Text("Этот источник пока не поддерживается на iOS").padding() }
            else { ProgressView() }
        }.navigationTitle(episode.name).task {
            do {
                let result=try await service.target(release:release,source:source,position:episode.position)
                media=result.directMediaURL; loaded=true
            } catch { failed=true }
        }
    }
}
#endif

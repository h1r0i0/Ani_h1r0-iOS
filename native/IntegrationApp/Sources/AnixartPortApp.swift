import SwiftUI
import AnixartPlatform

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var session:AccountSession?
    @Published private(set) var restoring=true
    @Published var notice:String?
    let auth:AuthenticationSession?
    let catalog:CatalogService?
    let episodes:EpisodeService?

    init() {
        if let transport=try? OriginalOrigin.makeTransport() {
            auth=AuthenticationSession(storage:KeychainSessionStore(service:"ru.h1r0.anixart.original-port"),transport:transport)
            catalog=CatalogService(transport:transport)
            episodes=EpisodeService(transport:transport)
        } else {
            auth=nil; catalog=nil; episodes=nil
        }
    }
    func restore() async {
        defer { restoring=false }
        do { session=try await auth?.restore() }
        catch { notice="Не удалось восстановить сессию." }
    }
    func signIn(_ login:String,_ password:String) async throws {
        guard let auth else { throw TransportError.invalidOrigin }
        session=try await auth.signIn(login:login,password:password)
    }
    func signOut() async {
        do { try await auth?.signOut(); session=nil }
        catch { notice="Не удалось удалить сохранённую сессию." }
    }
}

@main
@MainActor
struct AnixartPortApp:App {
    @StateObject private var state=AppState()
    var body:some Scene {
        WindowGroup {
            RootView(state:state)
        }
    }
}

@MainActor
private struct RootView:View {
    @ObservedObject var state:AppState
    @State private var showEmail=false
    // Temporary neutral integration style, not an asserted original palette.
    private var style:OriginalWelcomeStyle {
        OriginalWelcomeStyle(background:Color(uiColor:.systemBackground),foreground:.primary,accent:.red,
            titleFont:.system(size:34,weight:.bold),headingFont:.system(size:16),registrationFont:.system(size:15)) { _ in
                .init(fill:Color(uiColor:.secondarySystemBackground),foreground:.primary,cornerRadius:8,font:.system(size:16,weight:.medium))
            }
    }
    var body:some View {
        Group {
            if state.restoring { ProgressView() }
            else if let session=state.session,let catalog=state.catalog,let episodes=state.episodes {
                TabView {
                    NavigationStack { CatalogFlowView(service:catalog,episodes:episodes,token:session.token) }
                        .tabItem { Label("Главная",systemImage:"house") }
                    NavigationStack { CatalogFlowView(service:catalog,episodes:episodes,token:session.token,libraryMode:true) }
                        .tabItem { Label("Закладки",systemImage:"bookmark") }
                    NavigationStack {
                        List {
                            Text(session.login)
                            Button("Выйти",role:.destructive) { Task { await state.signOut() } }
                        }.navigationTitle("Профиль")
                    }.tabItem { Label("Профиль",systemImage:"person") }
                }
            } else {
                NavigationStack {
                    OriginalWelcomeView(style:style,logo:nil,providerIcon:{ _ in nil },
                        actions:.init(entry:{ entry in
                            if entry == .email { showEmail=true }
                            else { state.notice="Этот способ входа пока не перенесён." }
                        },registration:{state.notice="Регистрация пока не перенесена."},logo:{}))
                    .navigationDestination(isPresented:$showEmail) {
                        EmailSignInView { login,password in try await state.signIn(login,password) }
                    }
                }
            }
        }
        .task { await state.restore() }
        .alert("Anixart",isPresented:Binding(get:{state.notice != nil},set:{if !$0 {state.notice=nil}})) {
            Button("OK",role:.cancel) { state.notice=nil }
        } message:{ Text(state.notice ?? "") }
    }
}

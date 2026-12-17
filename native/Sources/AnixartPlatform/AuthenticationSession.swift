import Foundation

// Response schema corroborated by public unofficial API documentation;
// the actual 10.5 server response remains a required integration test.
public struct AccountSession: Codable, Equatable, Sendable {
    public let profileID: Int64
    public let login: String
    public let token: String
    public init(profileID: Int64, login: String, token: String) {
        self.profileID = profileID
        self.login = login
        self.token = token
    }
    fileprivate var valid: Bool { profileID > 0 && !login.isEmpty && !token.isEmpty }
}

public struct LoginResponse: Decodable, Sendable {
    public struct Profile: Decodable, Sendable {
        public let id: Int64
        public let login: String
    }
    public struct Token: Decodable, Sendable {
        public let token: String
    }
    public let code: Int
    public let profile: Profile?
    public let profileToken: Token?

    public func authenticatedSession() throws -> AccountSession {
        guard code == 0 else { throw AuthenticationError.rejected(code) }
        guard let profile, let profileToken else { throw AuthenticationError.incompleteResponse }
        let session = AccountSession(profileID: profile.id, login: profile.login, token: profileToken.token)
        guard session.valid else { throw AuthenticationError.incompleteResponse }
        return session
    }
}

public enum AuthenticationError: Error, Equatable {
    case rejected(Int), incompleteResponse, operationInProgress, cancelled, invalidStoredSession
}

public protocol SessionStorage: Sendable {
    func read() throws -> Data?
    func write(_ data: Data) throws
    func clear() throws
}

#if canImport(Security)
extension KeychainSessionStore: SessionStorage {}
#endif

/// Serializes session mutations. A sign-out invalidates any in-flight login
/// before its network response can restore the old session.
public actor AuthenticationSession {
    public typealias Sender = @Sendable (Endpoint) async throws -> LoginResponse
    private let storage: any SessionStorage
    private let send: Sender
    private var generation: UInt64 = 0
    private var busy = false
    private var session: AccountSession?

    public init(storage: any SessionStorage, send: @escaping Sender) {
        self.storage = storage
        self.send = send
    }
    public init(storage: any SessionStorage, transport: HTTPTransport) {
        self.storage = storage
        self.send = { endpoint in try await transport.send(endpoint, as: LoginResponse.self) }
    }

    public func restore() throws -> AccountSession? {
        guard !busy else { throw AuthenticationError.operationInProgress }
        guard let bytes = try storage.read() else { session = nil; return nil }
        guard let restored = try? JSONDecoder().decode(AccountSession.self, from: bytes), restored.valid else {
            session = nil
            try storage.clear()
            throw AuthenticationError.invalidStoredSession
        }
        session = restored
        return restored
    }

    public func signIn(login: String, password: String) async throws -> AccountSession {
        guard !busy else { throw AuthenticationError.operationInProgress }
        let endpoint = try OriginalAuthentication.signIn(login: login, password: password)
        generation &+= 1
        let requestGeneration = generation
        busy = true
        defer { if generation == requestGeneration { busy = false } }
        let response = try await send(endpoint)
        guard generation == requestGeneration, !Task.isCancelled else { throw AuthenticationError.cancelled }
        let next = try response.authenticatedSession()
        try storage.write(JSONEncoder().encode(next))
        session = next
        return next
    }

    public func signOut() throws {
        generation &+= 1
        busy = false
        session = nil
        try storage.clear()
    }
    public func current() -> AccountSession? { session }
}

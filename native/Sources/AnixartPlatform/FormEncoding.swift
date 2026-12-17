import Foundation

/// Retrofit @Field form encoding: encode UTF-8 bytes, including literal '+' and '&'.
public enum FormEncoding {
    public static func encode(_ fields: [(String, String)]) -> Data {
        func component(_ value: String) -> String {
            value.utf8.map { b -> String in
                if (65...90).contains(b) || (97...122).contains(b) || (48...57).contains(b) || [45, 46, 95, 126].contains(b) {
                    return String(UnicodeScalar(b))
                }
                if b == 32 { return "+" }
                return String(format: "%%%02X", Int(b))
            }.joined()
        }
        return Data(fields.map { component($0.0) + "=" + component($0.1) }.joined(separator: "&").utf8)
    }
}

public enum OriginalAuthentication {
    public enum InputError: Error, Equatable { case emptyLogin, emptyPassword }

    // Observed in official 10.5 APK, CI run 50179727630.
    public static func signIn(login: String, password: String) throws -> Endpoint {
        guard !login.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw InputError.emptyLogin }
        guard !password.isEmpty else { throw InputError.emptyPassword }
        return Endpoint(.post, path: "auth/signIn",
            body: FormEncoding.encode([("login", login), ("password", password)]),
            contentType: "application/x-www-form-urlencoded")
    }
}

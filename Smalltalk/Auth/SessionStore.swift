import Foundation

struct SessionStore {
    static let service = "com.smalltalk.auth"
    static let account = "session"

    static func load() -> AuthSession? {
        do {
            guard let data = try Keychain.readData(service: service, account: account) else {
                return nil
            }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(AuthSession.self, from: data)
        } catch {
            return nil
        }
    }

    static func save(_ session: AuthSession) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(session)
        try Keychain.saveData(data, service: service, account: account)
    }

    static func clear() throws {
        try Keychain.deleteData(service: service, account: account)
    }
}

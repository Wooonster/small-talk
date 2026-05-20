import Foundation
import os.log

enum AuthProviderFactory {
    static func make() -> AuthProvider {
        #if DEBUG
        if ProcessInfo.processInfo.environment["SMALLTALK_USE_MOCK_AUTH"] == "1" {
            return MockAuthProvider()
        }
        #endif

        do {
            return try LocalSQLiteAuthProvider(dbURL: defaultURL())
        } catch {
            os_log("Falling back to MockAuthProvider after SQLite auth init failed: %{public}@", "\(error)")
            return MockAuthProvider()
        }
    }

    private static func defaultURL() throws -> URL {
        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("smalltalk_auth.sqlite")
    }
}

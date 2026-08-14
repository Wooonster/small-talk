import Foundation
import SQLite3

enum SQLiteError: Error, LocalizedError {
    case failure(code: Int32, message: String)

    var errorDescription: String? {
        switch self {
        case .failure(let code, let message):
            return "SQLite error \(code): \(message)"
        }
    }
}

protocol Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws
}

private let transientDestructor = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

final class SQLite {
    private var db: OpaquePointer?

    init(url: URL) throws {
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let status = sqlite3_open_v2(url.path, &db, flags, nil)
        guard status == SQLITE_OK else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "Unable to open database."
            throw SQLiteError.failure(code: status, message: message)
        }
    }

    deinit {
        sqlite3_close(db)
    }

    var userVersion: Int32 {
        get {
            guard let statement = try? prepare("PRAGMA user_version") else { return 0 }
            defer { statement.finalize() }
            return (try? statement.step()) == true ? Int32(statement.int(0)) : 0
        }
        set {
            try? exec("PRAGMA user_version = \(newValue)")
        }
    }

    func exec(_ sql: String) throws {
        var error: UnsafeMutablePointer<CChar>?
        let status = sqlite3_exec(db, sql, nil, nil, &error)
        guard status == SQLITE_OK else {
            let message = error.map { String(cString: $0) } ?? lastMessage
            sqlite3_free(error)
            throw SQLiteError.failure(code: status, message: message)
        }
    }

    func prepare(_ sql: String) throws -> Statement {
        var statement: OpaquePointer?
        let status = sqlite3_prepare_v2(db, sql, -1, &statement, nil)
        guard status == SQLITE_OK, let statement else {
            throw SQLiteError.failure(code: status, message: lastMessage)
        }
        return Statement(statement: statement, database: db)
    }

    func transaction<T>(_ block: () throws -> T) throws -> T {
        try exec("BEGIN IMMEDIATE")
        do {
            let result = try block()
            try exec("COMMIT")
            return result
        } catch {
            try? exec("ROLLBACK")
            throw error
        }
    }

    private var lastMessage: String {
        db.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error."
    }
}

final class Statement {
    private var statement: OpaquePointer?
    private let database: OpaquePointer?

    init(statement: OpaquePointer, database: OpaquePointer?) {
        self.statement = statement
        self.database = database
    }

    deinit {
        finalize()
    }

    func bind(_ value: Bindable, at index: Int32) throws {
        try value.bind(to: statement, at: index)
    }

    func step() throws -> Bool {
        let status = sqlite3_step(statement)
        if status == SQLITE_ROW { return true }
        if status == SQLITE_DONE { return false }
        throw SQLiteError.failure(code: status, message: lastMessage)
    }

    func string(_ index: Int32) -> String? {
        guard let text = sqlite3_column_text(statement, index) else { return nil }
        return String(cString: text)
    }

    func int(_ index: Int32) -> Int64 {
        sqlite3_column_int64(statement, index)
    }

    func double(_ index: Int32) -> Double {
        sqlite3_column_double(statement, index)
    }

    func data(_ index: Int32) -> Data? {
        guard let bytes = sqlite3_column_blob(statement, index) else { return nil }
        let count = Int(sqlite3_column_bytes(statement, index))
        return Data(bytes: bytes, count: count)
    }

    func finalize() {
        if let statement {
            sqlite3_finalize(statement)
            self.statement = nil
        }
    }

    private var lastMessage: String {
        database.map { String(cString: sqlite3_errmsg($0)) } ?? "Unknown SQLite error."
    }
}

extension String: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        let status = sqlite3_bind_text(statement, index, self, -1, transientDestructor)
        guard status == SQLITE_OK else {
            throw SQLiteError.failure(code: status, message: "Unable to bind text.")
        }
    }
}

extension Int: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        try Int64(self).bind(to: statement, at: index)
    }
}

extension Int32: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        let status = sqlite3_bind_int(statement, index, self)
        guard status == SQLITE_OK else {
            throw SQLiteError.failure(code: status, message: "Unable to bind int.")
        }
    }
}

extension Int64: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        let status = sqlite3_bind_int64(statement, index, self)
        guard status == SQLITE_OK else {
            throw SQLiteError.failure(code: status, message: "Unable to bind int64.")
        }
    }
}

extension Double: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        let status = sqlite3_bind_double(statement, index, self)
        guard status == SQLITE_OK else {
            throw SQLiteError.failure(code: status, message: "Unable to bind double.")
        }
    }
}

extension Data: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        let status = withUnsafeBytes { bytes in
            sqlite3_bind_blob(statement, index, bytes.baseAddress, Int32(count), transientDestructor)
        }
        guard status == SQLITE_OK else {
            throw SQLiteError.failure(code: status, message: "Unable to bind blob.")
        }
    }
}

extension Optional: Bindable where Wrapped: Bindable {
    func bind(to statement: OpaquePointer?, at index: Int32) throws {
        switch self {
        case .some(let value):
            try value.bind(to: statement, at: index)
        case .none:
            let status = sqlite3_bind_null(statement, index)
            guard status == SQLITE_OK else {
                throw SQLiteError.failure(code: status, message: "Unable to bind null.")
            }
        }
    }
}

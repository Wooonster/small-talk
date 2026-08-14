import Foundation

enum AuthSchema {
    static func migrate(_ db: SQLite) throws {
        let version = db.userVersion

        if version < 1 {
            try db.transaction {
                try db.exec(
                    """
                    CREATE TABLE IF NOT EXISTS users (
                      id TEXT PRIMARY KEY NOT NULL,
                      username TEXT UNIQUE,
                      phone TEXT UNIQUE,
                      apple_sub TEXT UNIQUE,
                      display_name TEXT,
                      pw_hash BLOB,
                      pw_salt BLOB,
                      created_at REAL NOT NULL
                    );
                    """
                )

                try db.exec(
                    """
                    CREATE TABLE IF NOT EXISTS phone_challenges (
                      id TEXT PRIMARY KEY NOT NULL,
                      phone TEXT NOT NULL,
                      code_hash BLOB NOT NULL,
                      expires_at REAL NOT NULL,
                      attempts INTEGER NOT NULL DEFAULT 0
                    );
                    """
                )

                try db.exec(
                    "CREATE INDEX IF NOT EXISTS idx_phone_challenges_phone ON phone_challenges(phone);"
                )

                db.userVersion = 1
            }
        }
    }
}

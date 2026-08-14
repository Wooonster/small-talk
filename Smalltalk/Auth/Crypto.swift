import CommonCrypto
import CryptoKit
import Foundation
import Security

enum CryptoError: Error {
    case keyDerivationFailed(Int32)
}

enum Crypto {
    static func randomBytes(_ count: Int) -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)
        guard status == errSecSuccess else {
            fatalError("Secure random generation failed with status \(status).")
        }
        return Data(bytes)
    }

    static func pbkdf2(
        password: String,
        salt: Data,
        iterations: Int = 100_000,
        keyLength: Int = 32
    ) throws -> Data {
        var derived = [UInt8](repeating: 0, count: keyLength)
        let passwordBytes = Array(password.utf8)
        let saltBytes = Array(salt)

        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            passwordBytes,
            passwordBytes.count,
            saltBytes,
            saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            UInt32(iterations),
            &derived,
            derived.count
        )

        guard status == kCCSuccess else {
            throw CryptoError.keyDerivationFailed(status)
        }

        return Data(derived)
    }

    static func constantTimeEquals(_ a: Data, _ b: Data) -> Bool {
        guard a.count == b.count else { return false }

        var diff: UInt8 = 0
        for (left, right) in zip(a, b) {
            diff |= left ^ right
        }
        return diff == 0
    }

    static func sha256(_ data: Data) -> Data {
        Data(SHA256.hash(data: data))
    }

    static func sha256Hex(_ string: String) -> String {
        sha256(Data(string.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

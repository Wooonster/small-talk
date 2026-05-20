import Foundation
import os.log

protocol SMSCodeSender {
    func send(code: String, to phone: String) async throws
}

struct DevSMSCodeSender: SMSCodeSender {
    func send(code: String, to phone: String) async throws {
        let line = "[DevSMS] \(phone): \(code)"
        print(line)
        os_log("%{public}@", line)

        let directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let url = directory.appendingPathComponent("smalltalk_sms_log.txt")
        try line.write(to: url, atomically: true, encoding: .utf8)
    }
}

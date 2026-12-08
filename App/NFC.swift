import Foundation
import CoreNFC

/// Reads the serial number of any NFC tag (NTAG stickers, fobs, cards).
/// The serial is what Mu stores as an NFC key, so the tag needs no programming.
final class NFCReader: NSObject, NFCTagReaderSessionDelegate {
    static var available: Bool { NFCTagReaderSession.readingAvailable }

    private var session: NFCTagReaderSession?
    private var completion: ((String?) -> Void)?
    private var finished = false

    func scan(prompt: String, completion: @escaping (String?) -> Void) {
        guard NFCReader.available, let session = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693], delegate: self, queue: nil) else {
            completion(nil)
            return
        }
        self.completion = completion
        finished = false
        session.alertMessage = prompt
        self.session = session
        session.begin()
    }

    private func finish(_ value: String?) {
        guard !finished else { return }
        finished = true
        let done = completion
        completion = nil
        DispatchQueue.main.async { done?(value) }
    }

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        finish(nil)
        self.session = nil
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard let tag = tags.first else { return }
        session.connect(to: tag) { [weak self] error in
            if error != nil {
                session.invalidate(errorMessage: "Couldn't read that key. Try again.")
                return
            }
            let id: Data?
            switch tag {
            case .miFare(let t): id = t.identifier
            case .iso7816(let t): id = t.identifier
            case .iso15693(let t): id = t.identifier
            case .feliCa(let t): id = t.currentIDm
            @unknown default: id = nil
            }
            guard let id else {
                session.invalidate(errorMessage: "This tag has no serial number Mu can use.")
                return
            }
            session.alertMessage = "Key read."
            session.invalidate()
            self?.finish(id.map { String(format: "%02X", $0) }.joined())
        }
    }
}

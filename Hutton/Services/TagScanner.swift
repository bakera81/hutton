import CoreNFC

/// What to tell the person, inside the system NFC sheet, once a tag has been read.
enum ScanOutcome {
    case success(String)
    case failure(String)
}

/// Reads the factory ID of an NFC tag. Nothing is written, so any blank sticker works.
final class TagScanner: NSObject, NFCTagReaderSessionDelegate {
    typealias TagHandler = @MainActor (Data) -> ScanOutcome

    private var session: NFCTagReaderSession?
    private var onTag: TagHandler?

    static var isAvailable: Bool { NFCTagReaderSession.readingAvailable }

    @MainActor
    func scan(prompt: String, onTag: @escaping TagHandler) {
        guard session == nil else { return }
        // The main queue is what makes `assumeIsolated` below valid.
        guard let session = NFCTagReaderSession(
            pollingOption: [.iso14443, .iso15693], delegate: self, queue: .main
        ) else { return }
        self.onTag = onTag
        self.session = session
        session.alertMessage = prompt
        session.begin()
    }

    func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        // The system sheet already shows the person any error.
        guard session === self.session else { return }
        self.session = nil
        onTag = nil
    }

    func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard tags.count == 1, let tag = tags.first else {
            session.alertMessage = "More than one tag found. Hold just one near the phone."
            session.restartPolling()
            return
        }
        guard let id = Self.identifier(of: tag), TagCheck.hasStableID(id) else {
            session.invalidate(errorMessage: "That won't work as a tag. Use an NFC sticker or keyfob.")
            return
        }
        // Take the handler so one scan can never toggle the lock twice.
        guard let handler = onTag else { return }
        onTag = nil

        switch MainActor.assumeIsolated({ handler(id) }) {
        case .success(let message):
            session.alertMessage = message
            session.invalidate()
        case .failure(let message):
            session.invalidate(errorMessage: message)
        }
    }

    private static func identifier(of tag: NFCTag) -> Data? {
        switch tag {
        case .miFare(let tag): tag.identifier
        case .iso15693(let tag): tag.identifier
        // Bank cards and passports: often a random ID on every read.
        case .iso7816, .feliCa: nil
        @unknown default: nil
        }
    }
}

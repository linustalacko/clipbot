import AppKit

/// The complete record decision for one pasteboard change: read it, then check every text form for
/// secret patterns. A copy that matches a secret pattern is kept, but only briefly and only in
/// memory (`HistoryStore.secretLifetime`), so an important copy that happens to contain a key is
/// never lost outright.
public enum ClipGate {
    public enum Result: Codable, Equatable, Sendable {
        case record(CapturedClip)
        /// Contains a well-known secret format: keep in memory only, for `HistoryStore.secretLifetime`.
        case recordBriefly(CapturedClip)
        case skipped
    }

    public static func evaluate(items: [NSPasteboardItem]) -> Result {
        guard let clip = ClipCapture.capture(items: items) else { return .skipped }
        if clip.texts.contains(where: SecretFilter.looksLikeSecret) { return .recordBriefly(clip) }
        return .record(clip)
    }
}

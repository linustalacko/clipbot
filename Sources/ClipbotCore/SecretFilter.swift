import Foundation

/// Recognises well-known secret formats (API keys, private keys) in copied text, so such a copy
/// is kept only briefly and only in memory (`HistoryStore.secretLifetime`).
public enum SecretFilter {
    /// Token formats, matched against every token of the text (split on whitespace and the
    /// punctuation that surrounds keys in .env files, shell exports, JSON and prose).
    private static let tokenPatterns: [NSRegularExpression] = [
        #"^sk-[A-Za-z0-9_-]{32,}$"#,                 // OpenAI / Anthropic style
        #"^(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36,}$"#, // GitHub tokens
        #"^github_pat_[A-Za-z0-9_]{50,}$"#,           // GitHub fine-grained PAT
        #"^(AKIA|ASIA)[A-Z0-9]{16}$"#,                // AWS access key ID
        #"^xox[abposr]-[A-Za-z0-9-]{10,}$"#,          // Slack
        #"^(sk|rk)_live_[A-Za-z0-9]{24,}$"#,          // Stripe live secret / restricted
    ].map { try! NSRegularExpression(pattern: $0) }
    private static let pemPattern = try! NSRegularExpression(pattern: #"-----BEGIN [A-Z0-9 ]*PRIVATE KEY( BLOCK)?-----"#)
    private static let separators = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "=:\"'`,;()[]{}<>"))
    /// Clips longer than this are only checked for PEM blocks (keeps huge pastes cheap).
    private static let maxScannedLength = 200_000

    public static func looksLikeSecret(_ text: String) -> Bool {
        if text.contains("PRIVATE KEY"), matches(pemPattern, text) { return true }
        guard text.utf16.count <= maxScannedLength else { return false }
        for token in text.components(separatedBy: separators) where token.count >= 20 {
            if tokenPatterns.contains(where: { matches($0, token) }) { return true }
        }
        return false
    }

    private static func matches(_ re: NSRegularExpression, _ s: String) -> Bool {
        re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }
}

import Foundation

enum HinglishTransliteration {
    private static let devanagariWord = try! NSRegularExpression(
        pattern: #"[\u0900-\u0963\u0966-\u097F]+(?:[\u200C\u200D][\u0900-\u0963\u0966-\u097F]+)*"#
    )
    private static let medialSchwa = try! NSRegularExpression(
        pattern: #"(?<=[अ-औक-हक़-य़ा-ौ])([क-हक़-य़]़?)(?=[क-हक़-य़]़?[ा-ौ])"#
    )
    private static let bareFinalConsonant = try! NSRegularExpression(pattern: #"[क-हक़-य़]़?$"#)

    private static let commonSpellings = [
        "मैं": "main", "हैं": "hain", "हाँ": "haan", "हूँ": "hoon",
        "नहीं": "nahi", "यह": "yeh", "वह": "woh"
    ]

    static func romanize(_ text: String) -> String {
        var result = ""
        var cursor = text.startIndex
        for match in devanagariWord.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text) else { continue }
            result += text[cursor..<range.lowerBound]
            let preceding = result.last { !$0.isWhitespace && !"\"'“‘([{".contains($0) }

            let word = romanizeWord(String(text[range]))
            if preceding.map({ ".?!।॥".contains($0) }) ?? true {
                result += word.prefix(1).uppercased() + word.dropFirst()
            } else {
                result += word
            }
            cursor = range.upperBound
        }
        result += text[cursor...]
        return result.replacingOccurrences(of: "।", with: ".")
            .replacingOccurrences(of: "॥", with: ".")
    }

    private static func romanizeWord(_ word: String) -> String {
        if let spelling = commonSpellings[word] { return spelling }

        // Foundation retains Sanskrit's inherent vowel. Suppress common Hindi
        // schwas before applying its Devanagari-to-Latin transform.
        let prepared = medialSchwa.stringByReplacingMatches(
            in: word, range: NSRange(word.startIndex..., in: word), withTemplate: "$1्"
        )
        guard var latin = prepared.applyingTransform(.toLatin, reverse: false) else { return word }
        if word.count > 1, latin.hasSuffix("a"),
           bareFinalConsonant.firstMatch(in: word, range: NSRange(word.startIndex..., in: word)) != nil,
           !word.hasSuffix("्र"), !word.hasSuffix("्य") {
            latin.removeLast()
        }

        // Common Roman Hindi spellings use plain Latin letters and digraphs.
        if word.hasPrefix("आ"), latin.hasPrefix("ā") {
            latin.replaceSubrange(latin.startIndex...latin.startIndex, with: "aa")
        }
        let spellings: [(String, String)] = [
            ("i'ē", "iye"), ("'", ""), ("cch", "chh"), ("ch(?!h)", "chh"), ("c(?!h)", "ch"),
            ("ś", "sh"), ("ṣ", "sh"), ("ū", "oo"), ("m̐", "n"), ("ṁ", "n"), ("ṅ", "n"), ("ñ", "n")
        ]
        for (source, spelling) in spellings {
            latin = latin.replacingOccurrences(of: source, with: spelling, options: .regularExpression)
        }
        return latin.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en"))
    }
}

import Foundation

enum VerseMatcher {
    static func normalize(_ s: String) -> String {
        s.lowercased()
            .components(separatedBy: CharacterSet.punctuationCharacters).joined()
            .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
    }

    static func similarity(_ a: String, _ b: String) -> Double {
        let x = normalize(a)
        let y = normalize(b)
        if x == y { return 1.0 }
        if x.isEmpty || y.isEmpty { return 0.0 }
        let distance = levenshtein(x, y)
        let denom = Double(max(x.count, y.count))
        return 1.0 - Double(distance) / denom
    }

    static func matches(typed: String, target: String, threshold: Double = 0.95) -> Bool {
        similarity(typed, target) >= threshold
    }

    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let aChars = Array(a), bChars = Array(b)
        var prev = Array(0...bChars.count)
        var curr = Array(repeating: 0, count: bChars.count + 1)
        for i in 1...aChars.count {
            curr[0] = i
            for j in 1...bChars.count {
                let cost = aChars[i-1] == bChars[j-1] ? 0 : 1
                curr[j] = min(prev[j] + 1, curr[j-1] + 1, prev[j-1] + cost)
            }
            swap(&prev, &curr)
        }
        return prev[bChars.count]
    }
}

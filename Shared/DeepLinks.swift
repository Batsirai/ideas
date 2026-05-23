import Foundation

enum DeepLinks {
    static let scheme = "scriptureblocker"
    static let unlockHost = "unlock"

    struct UnlockRequest {
        var storeName: String
        var tokenBase64: String

        var url: URL {
            var c = URLComponents()
            c.scheme = scheme
            c.host = unlockHost
            c.queryItems = [
                URLQueryItem(name: "store", value: storeName),
                URLQueryItem(name: "token", value: tokenBase64)
            ]
            return c.url!
        }
    }

    static func parseUnlock(_ url: URL) -> UnlockRequest? {
        guard url.scheme == scheme, url.host == unlockHost,
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return nil
        }
        let store = comps.queryItems?.first(where: { $0.name == "store" })?.value
        let token = comps.queryItems?.first(where: { $0.name == "token" })?.value
        guard let store, let token else { return nil }
        return UnlockRequest(storeName: store, tokenBase64: token)
    }
}

import Foundation

struct UserSession {
    var userName: String
    var baseURL: URL
    var url: URL
    var data: Data
    var _storage: [Int]
    var user_id: Int
    var base64Encoded: String
    var isEmpty: Bool
    var isHTTPSOnly: Bool
}

func makeSession(url: URL, data: Data) -> UserSession {
    UserSession(
        userName: "", baseURL: url, url: url, data: data, _storage: [], user_id: 0,
        base64Encoded: "", isEmpty: true, isHTTPSOnly: false)
}

let data = Data()
let urlSession = makeSession(url: URL(string: "https://example.com/a")!, data: data)

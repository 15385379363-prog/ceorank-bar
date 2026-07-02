import Foundation

enum APIError: Error, Equatable {
    case unauthorized
    case notFound
    case badStatus(Int)
    case transport
}

struct APIClient {
    let server: String
    var session: URLSession = .shared

    func getMe(key: String) async throws -> MeResponse {
        var request = URLRequest(url: try url("/api/me"))
        request.setValue(key, forHTTPHeaderField: "x-tb-key")
        return try await send(request)
    }

    func getToday(key: String) async throws -> TodayResponse {
        var request = URLRequest(url: try url("/api/me/today"))
        request.setValue(key, forHTTPHeaderField: "x-tb-key")
        return try await send(request)
    }

    func startDevice(device: String) async throws -> DeviceStartResponse {
        var request = URLRequest(url: try url("/api/device/start"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(["device": device])
        return try await send(request)
    }

    func pollDevice(deviceCode: String) async throws -> DevicePollResponse {
        var request = URLRequest(url: try url("/api/device/poll"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(["device_code": deviceCode])
        return try await send(request)
    }

    func linkURL(userCode: String) throws -> URL {
        try url("/link.html?code=\(userCode)")
    }

    private func url(_ path: String) throws -> URL {
        guard let url = URL(string: server + path) else { throw APIError.transport }
        return url
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw APIError.transport }
            switch http.statusCode {
            case 200..<300:
                return try JSONDecoder().decode(T.self, from: data)
            case 401:
                throw APIError.unauthorized
            case 404:
                throw APIError.notFound
            default:
                throw APIError.badStatus(http.statusCode)
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.transport
        }
    }
}

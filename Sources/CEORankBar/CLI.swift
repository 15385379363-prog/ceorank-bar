import Foundation

enum CLI {
    static func selfTest() {
        let config = ConfigStore().load()
        let server = ServerResolver.resolve(config: config)
        guard let key = ProcessInfo.processInfo.environment["TOKENBOARD_KEY"] ?? config?.key else {
            print("missing key")
            Foundation.exit(2)
        }

        let client = APIClient(server: server)
        let sem = DispatchSemaphore(value: 0)
        Task {
            do {
                let me = try await client.getMe(key: key)
                print("me id=\(me.id) today=\(me.today?.text ?? me.today?.tokenText ?? "nil")")
                do {
                    let today = try await client.getToday(key: key)
                    print("today models=\(today.models.count) total=\(today.total.tokenText ?? "nil")")
                } catch APIError.notFound {
                    print("today unavailable=404")
                } catch {
                    print("today unavailable=error")
                }
                sem.signal()
            } catch APIError.unauthorized {
                print("unauthorized")
                sem.signal()
            } catch {
                print("network error")
                sem.signal()
            }
        }
        sem.wait()
    }

    static func deviceLoginTest() {
        let server = ServerResolver.resolve(config: ConfigStore().load())
        let approveKey = ProcessInfo.processInfo.environment["APPROVE_KEY"] ?? ""
        guard !approveKey.isEmpty else {
            print("missing approve key")
            Foundation.exit(2)
        }

        let client = APIClient(server: server)
        let sem = DispatchSemaphore(value: 0)
        Task {
            do {
                let started = try await client.startDevice(device: "CEORankBar device login test")
                print("device code=\(started.user_code)")
                try await approve(server: server, userCode: started.user_code, key: approveKey)
                let result = try await client.pollDevice(deviceCode: started.device_code)
                if result.status == "approved", let key = result.key {
                    try ConfigStore().save(.init(key: key, server: server))
                    print("approved and saved")
                } else {
                    print("poll status=\(result.status ?? "nil")")
                }
                sem.signal()
            } catch {
                print("device login error")
                sem.signal()
            }
        }
        sem.wait()
    }

    private static func approve(server: String, userCode: String, key: String) async throws {
        guard let url = URL(string: server + "/api/device/approve") else { throw APIError.transport }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(["code": userCode, "key": key])
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
    }
}

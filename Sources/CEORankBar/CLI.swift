import AppKit
import Foundation

enum CLI {
    // 把菜单栏图像的几种状态渲染成 PNG(2x,垫白底),供离线检查视觉效果。
    static func renderStatusSamples(to dir: String) {
        let samples: [(String, StatusDisplay)] = [
            ("data-zh", .data(money: "¥305", tokens: "6,289 万")),
            ("data-zh-big", .data(money: "¥1.2万", tokens: "3.5 亿")),
            ("data-en", .data(money: "¥305", tokens: "62.9M")),
            ("status-login", .status("等待登录")),
        ]
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for (name, display) in samples {
            let image = StatusBarRenderer.image(for: display)
            let scale: CGFloat = 2
            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(image.size.width * scale), pixelsHigh: Int(image.size.height * scale),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ) else { continue }
            rep.size = image.size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSColor.white.setFill()
            NSRect(origin: .zero, size: image.size).fill()
            image.draw(in: NSRect(origin: .zero, size: image.size))
            NSGraphicsContext.restoreGraphicsState()
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
            }
        }
        print("rendered \(samples.count) samples to \(dir)")
    }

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

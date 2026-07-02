import AppKit
import SwiftUI

@main
struct CEORankBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }

    init() {
        if CommandLine.arguments.contains("--self-test") {
            CLI.selfTest()
            Foundation.exit(0)
        }
        if CommandLine.arguments.contains("--device-login-test") {
            CLI.deviceLoginTest()
            Foundation.exit(0)
        }
        if let index = CommandLine.arguments.firstIndex(of: "--render-status"),
           CommandLine.arguments.indices.contains(index + 1) {
            CLI.renderStatusSamples(to: CommandLine.arguments[index + 1])
            Foundation.exit(0)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel()
    private var statusController: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusController = StatusItemController(model: model)
        model.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }
}

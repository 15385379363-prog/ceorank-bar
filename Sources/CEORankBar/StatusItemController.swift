import AppKit
import SwiftUI

@MainActor
final class StatusItemController {
    private let statusItem: NSStatusItem
    private let panel: NSPanel
    private let model: AppModel
    private var titleTask: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 500),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false)

        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        panel.hidesOnDeactivate = true
        panel.isReleasedWhenClosed = false
        panel.contentViewController = NSHostingController(rootView: DashboardView(model: model))

        if let button = statusItem.button {
            button.imagePosition = .imageOnly
            button.target = self
            button.action = #selector(togglePanel(_:))
            button.toolTip = "CEO Rank"
        }
        updateButton()

        titleTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.updateButton()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    // 内容没变就不重画,避免每秒白白渲染一张图。
    private var lastDisplay: StatusDisplay?

    private func updateButton() {
        let display = model.statusDisplay
        guard display != lastDisplay else { return }
        lastDisplay = display
        statusItem.button?.image = StatusBarRenderer.image(for: display)
    }

    deinit {
        titleTask?.cancel()
    }

    @objc private func togglePanel(_ sender: Any?) {
        if panel.isVisible {
            panel.close()
            return
        }
        guard let button = (sender as? NSStatusBarButton) ?? statusItem.button else { return }
        panel.setFrameOrigin(panelOrigin(button: button, size: panel.frame.size))
        panel.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }

    private func panelOrigin(button: NSStatusBarButton, size: NSSize) -> NSPoint {
        let buttonFrame = button.window?.convertToScreen(button.frame) ?? button.window?.frame ?? .zero
        let screen = button.window?.screen ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? .zero
        let preferredX = buttonFrame.midX - size.width / 2
        let x = min(max(preferredX, visibleFrame.minX + 8), visibleFrame.maxX - size.width - 8)
        let y = buttonFrame.minY - size.height - 4
        return NSPoint(x: x, y: max(y, visibleFrame.minY + 8))
    }
}

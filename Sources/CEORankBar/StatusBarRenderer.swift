import AppKit

// 菜单栏显示内容:有数据时是「金额 + token」双行,否则单行状态文字。
enum StatusDisplay: Equatable {
    case data(money: String, tokens: String)
    case status(String)
}

// 把菜单栏内容画成一张模板图:左边 T logo(仿网站 favicon 的圆角方框+T),
// 右边上下两行(上:今日预估金额,下:今日 token)。模板图由系统按菜单栏
// 深浅色自动着色,字体用系统字体(San Francisco)等宽数字,和菜单栏原生协调。
enum StatusBarRenderer {
    static let height: CGFloat = 22
    private static let logoSide: CGFloat = 15
    private static let gap: CGFloat = 5

    static func image(for display: StatusDisplay) -> NSImage {
        switch display {
        case .data(let money, let tokens):
            let moneyLine = line(money, size: 9, weight: .semibold, alpha: 1)
            let tokenLine = line(tokens, size: 9, weight: .medium, alpha: 0.68)
            let textWidth = ceil(max(moneyLine.size().width, tokenLine.size().width))
            return template(textWidth: textWidth) { textX in
                let lineHeight = moneyLine.size().height
                moneyLine.draw(at: NSPoint(x: textX, y: height - lineHeight - 0.5))
                tokenLine.draw(at: NSPoint(x: textX, y: 0.5))
            }
        case .status(let text):
            let statusLine = line(text, size: 11, weight: .regular, alpha: 0.85)
            return template(textWidth: ceil(statusLine.size().width)) { textX in
                statusLine.draw(at: NSPoint(x: textX, y: (height - statusLine.size().height) / 2))
            }
        }
    }

    private static func template(textWidth: CGFloat, drawText: @escaping (CGFloat) -> Void) -> NSImage {
        let width = 1 + logoSide + gap + textWidth + 1
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            drawLogo(in: NSRect(x: 1, y: (height - logoSide) / 2, width: logoSide, height: logoSide))
            drawText(1 + logoSide + gap)
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func drawLogo(in rect: NSRect) {
        let box = NSBezierPath(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), xRadius: 3.4, yRadius: 3.4)
        box.lineWidth = 1.4
        NSColor.black.setStroke()
        box.stroke()
        let mark = NSAttributedString(string: "T", attributes: [
            .font: NSFont.systemFont(ofSize: 9, weight: .bold),
            .foregroundColor: NSColor.black,
        ])
        let size = mark.size()
        mark.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2 + 0.2))
    }

    private static func line(_ text: String, size: CGFloat, weight: NSFont.Weight, alpha: CGFloat) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight),
            .foregroundColor: NSColor.black.withAlphaComponent(alpha),
        ])
    }
}

// 数字换算,规则照抄网站前端 src/lib/shared.js:中文直接用服务端格式化好的
// 「万/亿」串,英文从原始数值换算 K/M/B(设计规范第 6.4 条)。
enum NumText {
    static func trimNum(_ x: Double) -> String {
        let s: String
        if x >= 100 { s = String(format: "%.0f", x) }
        else if x >= 10 { s = String(format: "%.1f", x) }
        else { s = String(format: "%.2f", x) }
        guard s.contains(".") else { return s }
        var out = s
        while out.hasSuffix("0") { out.removeLast() }
        if out.hasSuffix(".") { out.removeLast() }
        return out
    }

    static func tokenEn(_ raw: Int) -> String {
        let n = Double(max(0, raw))
        if n < 1e3 { return String(max(0, raw)) }
        if n < 1e6 { return trimNum(n / 1e3) + "K" }
        if n < 1e9 { return trimNum(n / 1e6) + "M" }
        return trimNum(n / 1e9) + "B"
    }

    static func yuanEn(_ yuan: Int) -> String {
        let y = Double(max(0, yuan))
        if y < 1e3 { return "¥" + trimNum(y) }
        if y < 1e6 { return "¥" + trimNum(y / 1e3) + "K" }
        if y < 1e9 { return "¥" + trimNum(y / 1e6) + "M" }
        return "¥" + trimNum(y / 1e9) + "B"
    }
}

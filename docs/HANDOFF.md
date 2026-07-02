# CEO Rank Bar 阶段 0 交接

## 做了什么

- 新建 Swift Package Manager 工程 `CEORankBar`，macOS 14+，SwiftUI + AppKit 菜单栏应用，无 Dock 图标。
- 复用 CLI 配置文件 `~/.tokenboard.json`，字段为 `key` 和 `server`；app 写回时权限设为 `0600`。
- 支持设备码登录：`/api/device/start` -> 打开 `/link.html?code=...` -> `/api/device/poll`。
- 菜单栏显示服务端返回的今日 token 文本；弹窗显示今日消耗、我的排名、快捷跳转。
- 今日消耗接口 `/api/me/today` 不存在或报错时，只让今日区块显示暂无数据，排名和跳转继续可用。
- 放入 `THIRD_PARTY_NOTICES`，说明只参考 CodexBar 工程组织和弹窗结构，并附 MIT 声明。

## 构建运行

```bash
cd /Users/liujie/Desktop/ceorank-bar
swift build
CEORANK_SERVER=http://127.0.0.1:18080 .build/debug/CEORankBar
```

本地调试默认读 `~/.tokenboard.json`。也可以用环境变量覆盖服务端：

```bash
CEORANK_SERVER=http://127.0.0.1:18080 swift run CEORankBar --self-test
```

## 已验证

- `swift build` 通过。
- 本地 TokenBoard 服务：`PORT=18080 SITE_URL=http://127.0.0.1:18080 DB_PATH=/Users/liujie/Desktop/TokenBoard/data.db node server/index.js`。
- 本地开发库造了测试账号和 2026-07-02 今日上报，未碰生产库。
- `/api/me` 返回今日 `180 万`，新 `/api/me/today` 返回总量 `180 万`，模型拆分 `124 万 + 56 万`，与我的主页今日总量一致。
- `swift run CEORankBar --self-test` 返回 `me id=44 today=180 万`、`today models=2 total=180 万`。
- 设备码链路用本地服务验证：start -> approve -> poll -> 写回 `~/.tokenboard.json`，写回权限为 `0600`。
- 真实 app 无配置启动验证：菜单栏显示“等待登录”，弹窗显示设备码；用本地网页批准接口批准后，app 自动写回配置并刷新成 `180 万` 数据态。
- 401 验证：错误 key 返回 `unauthorized`。
- 断网/服务不可达验证：指向未监听的 `127.0.0.1:18081` 返回 `network error`。
- `/api/me/today` 404 验证：本地 mock 服务 `/api/me` 返回成功、`/api/me/today` 返回 404，app 自检输出 `today unavailable=404`。
- 菜单栏进程实际启动过，`pgrep -fl CEORankBar` 能看到 `.build/debug/CEORankBar`。
- 视觉检查：菜单栏标题显示 `180 万`；弹窗截图确认三块内容可见：今日消耗、我的排名、快捷跳转。

## 未验证

- 未做签名、公证、DMG、自动更新，阶段 0 不包含。
- 未连接生产 `https://ceorank.cn` 做真实登录或真实数据验证。
- 未做阶段 1/2 的本地日志扫描、自动上报、订阅额度、多工具汇总。

## 已知问题

- SwiftPM 直接运行的是调试可执行文件，不是正式 `.app` 包；内部版可先用，分发前需要再做 app bundle。
- 菜单栏标题目前直接显示服务端 token 文本，长文本由系统菜单栏自然裁切；如果以后要更精致再单独做压缩显示。

## 2026-07-02 晚 追加:菜单栏显示改版(主控完成)

- 菜单栏从纯文本改为模板图:T logo(仿网站 favicon)+ 右侧双行(上:今日预估金额,下:今日 token),系统字体等宽数字 9pt,单色模板图自动适配菜单栏深浅色。见 StatusBarRenderer.swift。
- 取数改为 /me 优先(和网站「我的看板」一致),/me/today 只作兜底——修掉审查遗留项 b。
- 英文系统下菜单栏 token 用 K/M/B、金额分段换算,规则照抄网站 src/lib/shared.js——修掉审查遗留项 a 的菜单栏部分(弹窗内英文单位待改)。
- 新调试命令:`swift run CEORankBar --render-status <目录>` 把四种菜单栏状态渲染成 2x PNG 离线检查。
- 验证:swift build 通过;四种状态 PNG 目检通过;新版已实际启动。

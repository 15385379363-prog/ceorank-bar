# CEO Rank Bar

[ceorank.cn](https://ceorank.cn) 官方 macOS 菜单栏小工具：常驻菜单栏看你今天烧了多少 AI token、花了多少钱（按官方 API 价估算）、在 CEO Rank 排第几，一键跳回网站。

![菜单栏效果](docs/assets/menubar-preview.png)

- 菜单栏：今日预估金额 + 今日 token，跟随系统深浅色
- 弹窗：今日按模型的消耗分布、日/月/总榜排名、快捷跳转
- 隐私：只读本机的 `~/.tokenboard.json` 登录配置、只调 ceorank.cn 接口；**不读、不传你的任何代码和项目内容**

## 安装（需要 macOS 14+，未签名阶段先从源码编译）

```bash
git clone https://github.com/15385379363-prog/ceorank-bar.git
cd ceorank-bar
swift build -c release
.build/release/CEORankBar &
```

没装过 Swift 工具链的话，第一次会提示安装 Xcode Command Line Tools，照提示装完重跑即可。

首次启动会自动打开浏览器走设备码授权（和 `tokenforbes-cli` 同一套账号体系，装过 CLI 的直接复用登录态，无需重复登录）。

## English

The official macOS menu bar companion for [ceorank.cn](https://ceorank.cn) — today's AI token burn and estimated cost (at official API prices) at a glance, plus your leaderboard rank. Requires macOS 14+. Build with `swift build -c release` and run `.build/release/CEORankBar`. On first launch it opens the device-code sign-in page; it only reads `~/.tokenboard.json` and talks to the ceorank.cn API — it never reads or uploads your code.

## 开发

```bash
swift build                                # 构建
swift run CEORankBar --self-test           # 连服务器自检（读 ~/.tokenboard.json）
swift run CEORankBar --render-status /tmp/x  # 离线渲染菜单栏四种状态成 PNG
```

交接与实现说明见 [docs/HANDOFF.md](docs/HANDOFF.md)。第三方声明见 [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES)。

## License

MIT

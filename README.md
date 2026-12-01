# GlucoSkin · 检棠网页壳

把 `https://www.gluco.com.cn/patients/index`（微泰「检棠医生」患者端）包成一个 iOS App 的外壳。
**它不是官方 App**，只是个人自用的网页容器；数据全部来自官方站点，壳本身不存储、不上传任何东西。

## 这个仓库做什么

| 能力 | 说明 |
|---|---|
| 加载站点 | WKWebView 打开患者端，桌面版/移动版页面都由站点自己决定 |
| 留住登录 | `WKWebsiteDataStore.default()` 持久化 Cookie / localStorage，下次打开不用重登 |
| 新窗口 | `target="_blank"`、`window.open` 一律在同一个 WebView 里打开，不会"点了没反应" |
| 附件下载 | PDF / 表格等不可内联的内容走下载，下载完弹系统分享，可存到「文件」或转给别的 App |
| 站外跳转 | `tel:`、`mailto:`、第三方 App 的 scheme 交给系统 |
| 手势 | 左滑返回 / 右滑前进、下拉刷新（**没有底部工具条**，整屏都是网页） |
| 屏幕 | 铺满整屏，跟随 iPhone Duo 内屏 7.6"（2007×2853）/ 外屏（1398×2034）与横竖屏自动重排 |
| 隐私遮挡 | 切到后台时盖一层黑幕，任务切换器里看不到血糖数字 |
| 门禁 | 启动、或切后台超过 60 秒回来，要求 Face ID / 指纹 / 密码；设备没设密码时自动放行 |

> 编译环境：GitHub Actions `xcode-27` 镜像，**Xcode 27.1+（iOS 27.1 SDK）**。
> iPhone Duo 这类新机型要用 27.1 以上的 SDK 打包才会原生分辨率显示，低版本 SDK 编的包在 Duo 上会被当作兼容模式。

## 拿包（不需要 Mac）

CI 只产**未签名 IPA**，签名在你手机上完成：

1. 打开 [Releases](../../releases)，下载 `GlucoSkin-unsigned.ipa`；
2. 用你平时签名的方式（自备证书的签名工具 / AltStore / Sideloadly 等）安装；
3. 首次打开会要 Face ID，验证完就是站点页面。

> 想改 bundle id（比如证书的 App ID 对不上）：改 `project.yml` 里的 `PRODUCT_BUNDLE_IDENTIFIER`，
> 同时改 `.github/workflows/build.yml` 顶部的 `BUNDLE_ID`（模拟器截图那步要用），推上去会自动重编。

## 改站点 / 改策略

只改 `Sources/AppConfig.swift`：

```swift
static let startURL = URL(string: "https://www.gluco.com.cn/patients/index")!
static let requiresFaceID = true      // 不需要门禁就改 false
static let relockAfter: TimeInterval = 60
```

## 必须知道的三件事

1. **合规**：`检棠医生` 是微泰医疗器械（杭州）的持证医疗软件，本仓库只是个人自用的浏览器外壳，
   与厂商无关，**不要分发、不要上架 App Store**。
2. **功能边界**：官方安卓 App 里的蓝牙血糖仪 / 胰岛素泵采集、CGM 绑定、扫码加院外管理都是原生 BLE 能力，
   网页版没有，这个壳也拿不到——它只能"看数据"，不能"采数据"。
3. **数据**：页面里是患者血糖、胰岛素泵参数、报警记录，属敏感健康信息。壳只把登录态留在 App 沙盒里，
   但设备本身请设好密码、别随手借人。

## 本地构建（有 Mac 时）

需要 Xcode 27.1 或更新（iOS 27.1 SDK）。

```bash
brew install xcodegen
xcodegen generate
open GlucoSkin.xcodeproj    # 选自己的 Team 就能真机跑
```

## 许可

个人使用。代码部分随意，但不含任何厂商资源；站点内容版权归微泰医疗所有。

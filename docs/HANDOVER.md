# GlucoSkin 交接文档

> 交接时间：2026-12-01
> 接手对象：任意接手的 AI / 开发者（下文用「你」）
> 仓库：https://github.com/1607931186/GlucoSkin （public）
> 当前提交：`3720905`（v0.3.0）

---

## 0. 一句话背景

用户（医生，手机是 **iPhone Duo**，折叠屏，iOS 27.1）想把 **「检棠医生」患者端网页** `https://www.gluco.com.cn/patients/index` 做成一个能在 iPhone 上安装的 App。
网页本身不能「编译」成 IPA，只能做 **WKWebView 套壳**。目前壳已经做完并跑通 CI，但用户对 **内容长宽没适配 Duo 内外屏/横竖屏** 不满意，于是转给 GPT 接手。前两版（v0.1.0、v0.1.1）底部有工具条，用户明确说**不要**，v0.3.0 已删除。

**你的首要目标**：让这个壳在 iPhone Duo 的内屏（2007×2853）、外屏（1398×2034）的**竖屏和横屏**下，内容都正确铺满、比例正常，且**没有任何多余按钮/工具条**。

---

## 1. 用户的硬约束（不要违反）

| 约束 | 说明 |
|---|---|
| 只自用 | 这是微泰医疗器械（杭州）的持证医疗软件（软著 2022SR1419975，3200+ 家医院在用）。**可以自己装，绝不能分发、不能上架 App Store**；仓库里不放厂商素材（页面/图标以外） |
| CI 只出未签名包 | 签名在用户 iPhone 上用他自备的第三方证书完成；**证书、描述文件、Apple ID 永不入仓、永不进 workflow** |
| 无 Apple 开发者账号 | 用户没有 Mac、没有开发者账号，也**不要建议他去申请**；一切走「我本地写码 → GitHub CI 出未签名 IPA → Release → 他手机签名装」 |
| 公开仓库 | 默认 public（Actions 免费）；除非用户明确说「走私密流程」才私有 |
| 不要额外啰嗦 | 用户是医生，上班 8–17，回复要短、要准；不确定就说不确定 |

---

## 2. 目标站点的事实（已实测，别重复挖）

| 项 | 事实 |
|---|---|
| 入口 | `https://www.gluco.com.cn/patients/index`（nginx，返回同一份 SPA 外壳） |
| 前端 | **Vue 2 + ElementUI + webpack** 单页应用，主包 `/static/js/app.bb411a03.js`（235 KB），路由懒加载 60 个 chunk |
| 路由 | `/login`、`/patients`、`/patients/index`、`/reports`、`/pdf/viewer`、`/pump`、`/agp`、`/agp/aidex`、`/alerts`、`/devices`、`/consultation`、`/quality`、`/bigscreen`、`/manage/*` 等（vue-router history 模式，nginx 对未知路径回 fallback 到 index.html） |
| API | `/api/**`（如 `/api/patient/profile`、`/api/patient/normal/gluGet`、`/api/patients`） |
| 鉴权 | 请求头 `X-CAF-Authorization-Token`、`sessionToken`、`X-TOKEN`；未登录返回 `{"success":false,"code":2000026,"msg":"鉴权信息不能为空！"}` |
| CORS | 全开（`access-control-allow-origin: *`、`allow-credentials: true`），所以 WebView 里不会有跨域问题 |
| PWA | **不是**。`/manifest.json`、`/service-worker.js` 都是 nginx 回退到同一份 HTML（200 但 content-type text/html），所以「添加到主屏幕」只能当书签 |
| 蓝牙 | **没有**。bundle 里 `bluetooth` 全是 SVG 图标名（`icon_bluetooth_gateway.svg`），没有 Web Bluetooth，也没有 WebSocket（实时数据靠轮询/刷新） |
| 官方 App | **安卓有**：`com.microtechmd.jiantang` v2.1.0.2；**iOS 没有**「检棠医生」，App Store 里只有「微泰动态 / 微泰动泰」（CGM 读数），院外管理走**微信小程序「检棠」** |
| 站点 logo | `static/img/h_logo.89fe13b4.png`（160×212，徽标+文字，是目前最清晰的原图）、`static/img/s_logo.a0c12e39.png`（3334×3334，纯文字版，无徽标） |
| 图标（favicon） | `/favicon.ico`（128×128，32bpp），**是另一个绿色图形，不是徽标**，别用它当 App 图标 |

> 注意：以上靠 curl + 静态 bundle 分析得出。**「用户能不能在壳里登录」没有验证过**——账号可能是院内 SSO / 工号 / IP 白名单。这是当前最大的未知项。

---

## 3. 已完成的东西

### 3.1 仓库结构

```
project.yml                  XcodeGen 工程描述（唯一工程源，不提交 .xcodeproj）
Sources/AppConfig.swift      站点地址、Face ID 开关
Sources/AppLock.swift        Face ID / 指纹门禁（LocalAuthentication）
Sources/GlucoSkinApp.swift   SwiftUI 入口、锁屏、后台隐私遮挡
Sources/WebBrowser.swift     WKWebView 容器（导航/新窗口/下载/错误重试）
Sources/Info.plist           Info.plist（含 NSFaceIDUsageDescription）
Assets.xcassets/AppIcon…     1024 单尺寸图标（官方蓝徽标）
.github/workflows/build.yml  未签名 IPA（xcode-27 镜像）+ 模拟器截图
README.md / AGENTS.md        给人和 AI 的说明
```

### 3.2 版本历史

| 版本 | 内容 |
|---|---|
| v0.1.0 | 首版：WKWebView + 底部工具条 + Face ID + 隐私遮挡 |
| v0.1.1 | 换官方蓝色徽标图标（从 `h_logo` 抠出徽标，抠掉「检棠®医生」文字） |
| v0.2.0 | CI 切到 `xcode-27` 镜像 + Xcode 27.1（iOS 27.1 SDK），修 SIGPIPE 崩溃 |
| **v0.3.0** | **删除底部工具条**，WebView 贴四边铺满整屏，四向旋转，Duo 展开折叠重排 |

### 3.3 已实测的产物证据（v0.3.0）

```
CFBundleIdentifier            com.yinuoma.glucoskin
CFBundleDisplayName           检棠
CFBundleShortVersionString    0.3.0
CFBundleVersion               4
DTSDKName                     iphoneos27.1
DTXcode                       2710
DTXcodeBuild                  27A9275          ← Xcode 27.1
MinimumOSVersion              18.0
Mach-O                        arm64
LC_BUILD_VERSION              minos 18.0.0 / sdk 27.1.0 / platform iOS
UISupportedInterfaceOrientations  竖屏、倒屏、左横、右横
```

- IPA 体积 ~843 KB，asset 名 `GlucoSkin-unsigned.ipa`
- 模拟器（iPhone Duo，iOS 27.1）截图 **2007×2853**，即 Duo **内屏竖屏**分辨率 → 说明已经是按 Duo 真实分辨率渲染，不是兼容模式缩放
- 二进制里 `UIToolbar`、`chevron.backward`、`safari`、`square.and.arrow.up`、`arrow.clockwise` 全部**不存在**（不是隐藏，是删了）

### 3.4 当前行为

- 打开就是网页，无任何壳的 UI；只有顶部 2px 加载进度条
- 左滑返回 / 右滑前进（`allowsBackForwardNavigationGestures`）
- 下拉刷新
- `target="_blank"` / `window.open` 在同一个 WebView 打开
- PDF / 表格这类不能内联的内容走下载，下完弹系统分享（可存「文件」）
- `tel:/mailto:/`第三方 scheme 交给系统
- 加载失败底部浮出「网络好像不通 · 点这里重试」，平时隐藏
- 启动 / 切后台 >60s 回来要 Face ID（设备没设密码时自动放行）
- 切后台盖黑幕，任务切换器看不到数据
- Cookie / localStorage 落在 `WKWebsiteDataStore.default()`，重启保持登录态

---

## 4. 构建管道（重点：三个坑都踩过）

### 4.1 必须用 `xcode-27` 镜像

```yaml
runs-on: xcode-27        # 镜像基于 macOS 27，默认 Xcode 27.1 (27A9275)
```

- `macos-15` / `macos-26` 镜像最高只有 **Xcode 26.6**，iOS 26 SDK 编出来的包在 Duo 上会被当兼容模式 → 用户明确要求 **Xcode 27.1+**
- `xcode-27` 镜像里同时装了 27.2 / **27.1（默认）** / 27.0，workflow 里有版本断言（<27.1 直接 `::error::` 失败）
- 镜像自带 `xcrun simctl` 的 **iPhone Duo** 模拟器（iOS 27.1 与 27.2 都有）

### 4.2 坑①：Xcode 27 的 `xcodebuild` 遇到 SIGPIPE 会崩

```bash
# ❌ 不要这样写，Xcode 27 会抛 NSException: Broken pipe，exit 134
xcodebuild -version | head -1

# ✅ 写文件再读
xcodebuild -version > /tmp/xcode-version.txt 2>&1
cat /tmp/xcode-version.txt
```

同类的 `unzip -l x.ipa | head -20` 也改成写文件再 head（`pipefail` 下可能被杀）。

### 4.3 坑②：iPhone Duo 有两块屏，`simctl screenshot` 必须指定

```
Cannot choose between 2 displays. Specify one with --display:
   --display=3  LCD-1 (primary-1) 2007x2853     ← 内屏（展开）
   --display=1  LCD (primary)     1398x2034     ← 外屏（折叠）
```

workflow 里已写成「先不带参数试，失败就逐个 `--display=LCD-1 / 3 / LCD / 1` 试」。**注意**：display id 在不同 runtime 下可能变化，所以按「先试再列」处理。

### 4.4 坑③：Xcode 打的图标是 CgBI PNG，ffmpeg 解不开

`AppIcon60x60@2x.png` 是苹果私有 CgBI 格式（`iDOT`/`CgBI` chunk），ffmpeg 报 `inflate returned error -3`。要验图标对不对，用：

```python
raw = zlib.decompressobj(-15).decompress(idat)   # -15 = raw deflate，跳过 zlib header
# 然后 bpp=4，CgBI 的字节序是 BGRA，不是 RGBA
```

### 4.5 发版流程

```bash
git add -A && git commit -m "..."
git tag -a v0.4.0 -m "..."
git push origin main v0.4.0     # tag 触发：build job + preview job（Release 只打 tag 时出）
```

- `paths-ignore: **.md`：只改文档不会触发构建
- `preview` job（模拟器截图）只在 tag 或手动 `workflow_dispatch` 时跑
- 手动跑：`gh workflow run build.yml --ref main`
- 验证包：

```bash
gh release download v0.3.0 -R 1607931186/GlucoSkin -p "*.ipa"
unzip -o -q GlucoSkin-unsigned.ipa -d x
plutil -p x/Payload/GlucoSkin.app/Info.plist | grep -E 'DTSDKName|DTXcode|MinimumOSVersion'
```

> GitHub CLI 已在本机授权（`Harness/.tools/gh_2.105.0_linux_amd64/bin/gh`，配置目录 `Harness/.tools/ghconfig`）。如果换机器，重新 `gh auth login` 即可（需要 `repo` + `workflow` scope）。

---

## 5. 用户当前的不满（你要解决的核心）

原话：

> 1. 实际内容显示的长宽，应该适配 iPhone Duo 内外屏的竖屏和横屏分辨率。
> 2. 下面有好几个前进、后退选择，浏览器打开、分享这种按钮就不必要出现了。

第 2 条 **v0.3.0 已经做完了**（工具条删干净）。第 1 条**还没解决**，也是你接手的主要原因。

### 5.1 可能的原因（按概率排序，需要实测确认）

1. **他装的是旧包**：v0.1.1 / v0.2.0 底部有工具条、且 v0.1.1 用 iOS 26 SDK 编译，在 Duo 上是兼容模式（画面被缩放到一个固定比例的框里，四周留黑/白边）。→ 先让他确认装的是 v0.3.0。
2. **站点自己的 H5 布局不吃宽屏**：这是最可能的技术原因。站点的 `<meta name="viewport">` 是
   `width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no`，**没有 `viewport-fit=cover`**。
   - 没有 `viewport-fit=cover` → iOS 会把网页内容限制在安全区内，刘海/圆角/Home 条区域留白，横屏两侧也会有明显内缩；
   - 如果它内部用 375/750 设计稿的 `rem` 布局，在 7.6 吋宽屏上不会拉伸，而是两侧大留白或整体居中 —— 视觉上就是「长宽不对」。
3. **我们的 WebView 安全区处理**：v0.3.0 把 WebView 钉到 `view` 四边（不吃 safe area），但保留 `contentInsetAdjustmentBehavior` 默认值（`.automatic`）→ WKWebView 会自己在内容上加减 safe-area inset。这在「横屏两侧 + 展开」时可能表现为内容居中、两侧有余量。

### 5.2 建议的修法（给接手的人）

按顺序试，**每步都只改一处、出一版**，方便定位：

**A. 先注入 viewport**
在 `WKNavigationDelegate.didFinish` 里注入一段 JS，把 meta viewport 补上 `viewport-fit=cover`，并确保宽度跟随：

```javascript
(function () {
  var m = document.querySelector('meta[name=viewport]');
  if (!m) { m = document.createElement('meta'); m.name = 'viewport'; document.head.appendChild(m); }
  m.setAttribute('content',
    'width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover');
})();
```

**B. 让内容忽略安全区留白**
如果站点用 `padding` 或 `env(safe-area-inset-*)`，配合 `viewport-fit=cover` 后它才会真正铺满。
必要时注入一小段 CSS：

```css
html, body { width: 100%; height: 100%; margin: 0; }
```

**C. 判断是不是「展开态」，据宽度做适配**
Duo 内屏展开时 `view.bounds.width` ≈ 800–1000pt（2007px @3x 反推，或按实测值），外屏 ≈ 466pt。
可以在 `viewDidLayoutSubviews` 里按宽度切换 `WKWebView.pageZoom`（慎用，会让字号变小，用户可能不喜欢）或者只做「宽度报告」用于调试。

**D. 用调试版量真实尺寸**
加一个只在 Debug 生效的按钮/摇动，弹 `window.innerWidth x window.innerHeight`、`visualViewport.width`、以及 `getComputedStyle(document.body).width`，把数字截图发回来——比猜快得多。**建议你接手后第一步就做这个**。

**E. 如果确实是站点 rem 布局**
那就只能在注入层做缩放：给 `document.documentElement.style.fontSize` 按 `innerWidth/375` 重算（相当于把设计稿等比放大），或给 body 加 `transform: scale()`。这两个都会影响站点原有视觉，**必须先问用户能不能接受**。

### 5.3 验证方法（没有 Mac 也能验）

- 打 tag 出包后，CI 的 `preview` job 会在 **iPhone Duo 模拟器**里装 App 并截图（`simulator-preview` artifact），截图尺寸就是实际渲染尺寸；
- 想要横屏截图，可以在 workflow 里加 `xcrun simctl io --display=…` 之前先把模拟器转到横屏（`simctl` 没有直接旋转命令，可在 App 里支持横屏后靠 UI 测试旋转，或者用 `applesimutils` 之类工具）；
- 图标/包结构验证见 4.4。

---

## 6. 代码结构与设计原因（改的时候别踩回去）

### `Sources/AppConfig.swift`

```swift
static let startURL = URL(string: "https://www.gluco.com.cn/patients/index")!
static let requiresFaceID = true
static let relockAfter: TimeInterval = 60
```

### `Sources/WebBrowser.swift`（核心）

| 设计 | 原因 |
|---|---|
| `configuration.websiteDataStore = .default()` | 默认（非瞬时）存储，Cookie/localStorage 才留得住登录态 |
| `webView.allowsBackForwardNavigationGestures = true` | 替代返回/前进按钮（用户不要按钮） |
| `scrollView.refreshControl` | 替代刷新按钮 |
| `decidePolicyFor navigationAction`：http/https/about/blob 放行，其他 scheme 交给系统 | **不要做站外域名拦截**——登录可能是 SSO 跳转到别的域名，拦了会登不进去 |
| `decidePolicyFor navigationResponse`：`!canShowMIMEType` → `.download` | PDF/表格在 WKWebView 里打不开，走下载+分享 |
| `createWebViewWith` 返回 nil 并在同一 WebView 里 load | 否则页面里 `target="_blank"` 的链接「点了没反应」 |
| `runJavaScriptAlert/ConfirmPanel` 自己弹 UIAlertController | 不实现的话站点里的 `alert/confirm` 会静默失效，行为怪 |
| `viewDidLayoutSubviews` 里 `setNeedsLayout()` | Duo 展开/折叠、旋转时窗口尺寸变化，避免 WebView 还按旧尺寸排版 |
| 没有 UIToolbar | 用户明确不要（**别加回来**） |

### `Sources/GlucoSkinApp.swift`

- SwiftUI `@main` + `UIViewControllerRepresentable` 包 `WebViewController`
- `AppLock`：`canEvaluatePolicy` 失败（模拟器/没设密码）→ **自动放行**，别把用户锁在外面
- `scenePhase != .active` 时盖 `PrivacyCover`（纯黑 + 图标，不截屏，避免数据残留）

### `Sources/Info.plist`

- `UISupportedInterfaceOrientations` 四个方向都要（Duo 折叠后可能倒置手持）
- `UILaunchScreen` 空 dict：没它 iOS 会按老尺寸启动 → 兼容模式
- `NSFaceIDUsageDescription` 必须有，否则 Face ID 直接失败

---

## 7. 不要做的事

1. **不要加证书 / 描述文件 / Apple ID 到仓库或 CI**；也不要建议用户去申请开发者账号（他没有 Mac）。
2. **不要改成私有仓库 / 不要加签名步骤**——CI 永远只出未签名 IPA。
3. **不要分发**：这是持证医疗器械软件（检棠），用户自己装没问题，公开分发/上架侵权且不合规。
4. **不要把厂商页面素材、抓包数据、接口文档放进仓库**。
5. **不要逆向 API 自写原生界面**（会随版本失效，也违反服务条款）。
6. **不要加回底部工具条**，也不要加自定义 tab/侧栏把页面挤小。
7. **不要在 workflow 里用 `xcodebuild -version | head`**（见 4.2）。
8. 别把 `macos-15` / `macos-26` 改回去（用户明确要 27.1+）。

---

## 8. 需要问用户的事（开工前先确认）

1. 你现在装的是 **v0.3.0** 吗？还是旧的 v0.1.x / v0.2.0？（这决定「留白」是不是旧包造成的）
2. 「长宽不对」具体是：四周留白？两侧黑边？内容被缩小成一个小框？还是文字/图表变得很小？（最好截个图）
3. 是**内屏展开**时明显，还是**外屏折叠**时也明显？横屏呢？
4. 账号登录能进去吗？如果登不进（院内 SSO / 工号），先解决登录，谈适配没意义。
5. 你要的是**患者端**（`/patients/index`）还是**医生端**（`/patients`、`/manage/*`，看全院患者）？
6. 能不能接受「为了铺满而整体缩放页面」（会改变字号），还是只接受「原样铺满、不改字号」？

---

## 9. 常用命令速查

```bash
# 进入项目
cd /vol1/@appshare/fn-deepseek-harness/Harness/glucoskin

# 本地改完 → 发版
git add -A && git commit -m "说明"
git tag -a v0.4.0 -m "v0.4.0 说明"
git push origin main v0.4.0

# 看 CI
gh run list -R 1607931186/GlucoSkin --limit 5
gh run view <id> -R 1607931186/GlucoSkin --log-failed

# 手动触发（不打包）
gh workflow run build.yml -R 1607931186/GlucoSkin --ref main

# 验包
gh release download v0.3.0 -R 1607931186/GlucoSkin -p "*.ipa"
unzip -o -q GlucoSkin-unsigned.ipa -d x
plutil -p x/Payload/GlucoSkin.app/Info.plist
```

> 注意：workflow 里 `SCHEME=GlucoSkin`、`BUNDLE_ID=com.yinuoma.glucoskin`、`project.yml` 里 `PRODUCT_BUNDLE_IDENTIFIER` 三处要一起改（改签名用的 App ID 时）。

---

## 10. 最后

- 这个壳已经能装、能开、能显示网页，**没有编译错误、没有 CI 红灯**（v0.3.0 两个 job 都 success）；
- 剩下的只有「显示比例」这一个体验问题，而且是**可控可调**的，不是架构问题；
- 用户不是不耐心，他是在等一个**看得见的改进**——每版只改一处、把模拟器截图一起给他，比一次改五处更容易收敛。

祝顺利。

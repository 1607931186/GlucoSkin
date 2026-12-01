# AGENTS.md · GlucoSkin

给以后接手这个仓库的 AI / 人看的约定。

## 硬规矩

- **CI 只产未签名 IPA**：证书、描述文件、Apple ID 口令永不入仓，也永不写进 workflow。
- 默认公开仓库；需要私密时由主人明确说。
- 不把厂商资源（图标、字体、页面素材、抓包数据）放进仓库。

## 结构

```
project.yml                  XcodeGen 工程描述（唯一的工程源）
Sources/AppConfig.swift      站点地址 / 门禁开关（改这里换页面）
Sources/AppLock.swift        Face ID 门禁
Sources/GlucoSkinApp.swift   SwiftUI 入口、锁屏、隐私遮挡
Sources/WebBrowser.swift     WKWebView 容器：导航、新窗口、下载、错误提示
Sources/Info.plist           Info.plist（含 FaceID 用途说明）
Assets.xcassets/AppIcon      App 图标（1024 单尺寸）
.github/workflows/build.yml  未签名 IPA + 模拟器截图
```

## 约定

- 只支持 iPhone、iOS 18+，不接 Catalyst。
- **CI 必须用 `xcode-27` 镜像 + Xcode 27.1+（iOS 27.1 SDK）**：target 机器是 iPhone Duo，低版本 SDK 会被当兼容模式；workflow 里有版本断言，不达标直接失败。
- 判空/失败要给出可点的「重试」入口，不要让人对着白屏。
- 任何新加的跳转逻辑，先保证登录流程不被拦（宁可少拦，也不要拦断 SSO）。

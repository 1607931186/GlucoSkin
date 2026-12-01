import Foundation

/// 套壳的全局配置。想换站点、换门禁策略，改这里就够。
enum AppConfig {
    /// 壳加载的入口地址（检棠医生 · 患者端）
    static let startURL = URL(string: "https://www.gluco.com.cn/patients/index")!

    /// 是否需要 Face ID / 指纹门禁
    static let requiresFaceID = true

    /// 切后台超过这么多秒，回来要重新验证
    static let relockAfter: TimeInterval = 60
}

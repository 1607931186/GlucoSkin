import SwiftUI

@main
struct GlucoSkinApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var lock = AppLock()

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground)
                .ignoresSafeArea(.container)

            WebShell()

            if lock.isLocked {
                LockOverlay(lock: lock)
                    .transition(.opacity)
            }

            if scenePhase != .active {
                PrivacyCover()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: lock.isLocked)
        .onAppear {
            if lock.isLocked {
                lock.unlock()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            lock.handle(phase)
        }
    }
}

/// WKWebView 的 SwiftUI 包装
struct WebShell: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WebViewController {
        WebViewController()
    }

    func updateUIViewController(_ controller: WebViewController, context: Context) {}
}

/// 锁屏
struct LockOverlay: View {
    @ObservedObject var lock: AppLock

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.04, green: 0.16, blue: 0.29),
                                    Color(red: 0.0, green: 0.54, blue: 0.50)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 44, weight: .light))
                Text("检棠")
                    .font(.title3.weight(.semibold))
                Text("需要验证身份才能查看数据")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.75))

                Button {
                    lock.unlock()
                } label: {
                    Label("解锁", systemImage: "faceid")
                        .font(.headline)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(.white.opacity(0.16), in: Capsule())
                }
                .foregroundStyle(.white)
                .padding(.top, 8)
            }
            .foregroundStyle(.white)
        }
    }
}

/// 切到后台时的遮挡，防止任务切换器里露出数据
struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 10) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 34, weight: .light))
                Text("已隐藏")
                    .font(.footnote)
            }
            .foregroundStyle(.white.opacity(0.6))
        }
    }
}

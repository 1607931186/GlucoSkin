import UIKit
import WebKit

/// 纯浏览壳：网页填满 SwiftUI 提供的可用区域，不放任何工具条。
/// 返回/前进靠侧滑手势，刷新靠下拉，出错时才有可点的重试条。
final class WebViewController: UIViewController {

    private var webView: WKWebView!
    private let progressView = UIProgressView(progressViewStyle: .bar)
    private let errorButton = UIButton(type: .system)

    private var downloads: [ObjectIdentifier: URL] = [:]
    private var observations: [NSKeyValueObservation] = []

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        buildWebView()
        buildErrorButton()
        loadStartURL()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // iPhone Duo 展开 / 折叠、内外屏切换、横竖屏旋转都会改窗口尺寸：
        // 让 WebView 与进度条重新贴合一次，避免残留上一块屏的宽度。
        webView.setNeedsLayout()
    }

    // MARK: - 搭建

    private func buildWebView() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()   // 持久化 Cookie / localStorage，登录态不会丢
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.addUserScript(PatientOverviewLayout.userScript)

        let web = WKWebView(frame: .zero, configuration: configuration)
        web.translatesAutoresizingMaskIntoConstraints = false
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.scrollView.alwaysBounceVertical = true
        web.isOpaque = false
        web.backgroundColor = .systemBackground

        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
        web.scrollView.refreshControl = refresh
        webView = web

        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressView.progressTintColor = UIColor(red: 0.0, green: 0.54, blue: 0.50, alpha: 1.0)
        progressView.trackTintColor = .clear
        progressView.isHidden = true

        view.addSubview(web)
        view.addSubview(progressView)

        // 填满控制器的可用区域，由 SwiftUI 根视图绘制安全区背景。
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.topAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            progressView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        observations.append(web.observe(\.estimatedProgress, options: [.new]) { [weak self] web, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                let value = Float(web.estimatedProgress)
                self.progressView.progress = value
                self.progressView.isHidden = value >= 0.999
            }
        })
    }

    /// 只在加载失败时出现，平时完全看不见
    private func buildErrorButton() {
        errorButton.translatesAutoresizingMaskIntoConstraints = false
        errorButton.isHidden = true
        errorButton.setTitle("网络好像不通 · 点这里重试", for: .normal)
        errorButton.titleLabel?.font = .preferredFont(forTextStyle: .footnote)
        errorButton.backgroundColor = .secondarySystemBackground
        errorButton.layer.cornerRadius = 12
        errorButton.addTarget(self, action: #selector(reloadPage), for: .touchUpInside)
        view.addSubview(errorButton)

        NSLayoutConstraint.activate([
            errorButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            errorButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            errorButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            errorButton.heightAnchor.constraint(equalToConstant: 40),
        ])
    }

    // MARK: - 加载

    private func loadStartURL() {
        var request = URLRequest(url: AppConfig.startURL)
        request.cachePolicy = .useProtocolCachePolicy
        request.timeoutInterval = 30
        webView.load(request)
    }

    // MARK: - 动作（只留下拉刷新与错误重试）

    @objc private func pulledToRefresh() {
        webView.reload()
    }

    @objc private func reloadPage() {
        errorButton.isHidden = true
        if webView.url == nil {
            loadStartURL()
        } else {
            webView.reload()
        }
    }

    private func presentShare(with items: [Any]) {
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = view
        activity.popoverPresentationController?.sourceRect = view.bounds
        present(activity, animated: true)
    }

    private func showError(_ error: Error) {
        let nsError = error as NSError
        if nsError.code == NSURLErrorCancelled { return }
        webView.scrollView.refreshControl?.endRefreshing()
        errorButton.isHidden = false
    }
}

// MARK: - WKNavigationDelegate

extension WebViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        errorButton.isHidden = true
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.scrollView.refreshControl?.endRefreshing()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showError(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showError(error)
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = (url.scheme ?? "").lowercased()
        if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" {
            decisionHandler(.allow)
            return
        }

        // tel: mailto: 以及第三方 App 唤醒，交给系统
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationResponse: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        if navigationResponse.canShowMIMEType {
            decisionHandler(.allow)
        } else {
            // PDF / 表格这类附件：走下载，再分享出去
            decisionHandler(.download)
        }
    }

    func webView(_ webView: WKWebView,
                 navigationAction: WKNavigationAction,
                 didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView,
                 navigationResponse: WKNavigationResponse,
                 didBecome download: WKDownload) {
        download.delegate = self
    }
}

// MARK: - WKUIDelegate

extension WebViewController: WKUIDelegate {

    /// target="_blank" / window.open：留在壳里打开，别让它"点了没反应"
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView,
                 runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }
}

// MARK: - WKDownloadDelegate

extension WebViewController: WKDownloadDelegate {

    func download(_ download: WKDownload,
                  decideDestinationUsing response: URLResponse,
                  suggestedFilename: String,
                  completionHandler: @escaping (URL?) -> Void) {
        let manager = FileManager.default
        let directory = manager.temporaryDirectory.appendingPathComponent("GlucoSkin", isDirectory: true)
        try? manager.createDirectory(at: directory, withIntermediateDirectories: true)

        let name = suggestedFilename.isEmpty ? "download" : suggestedFilename
        var target = directory.appendingPathComponent(name)
        if manager.fileExists(atPath: target.path) {
            let stem = target.deletingPathExtension().lastPathComponent
            let suffix = Int(Date().timeIntervalSince1970)
            target = directory.appendingPathComponent("\(stem)-\(suffix).\(target.pathExtension)")
        }

        downloads[ObjectIdentifier(download)] = target
        completionHandler(target)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let file = downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        DispatchQueue.main.async { self.presentShare(with: [file]) }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloads.removeValue(forKey: ObjectIdentifier(download))
        DispatchQueue.main.async { self.showError(error) }
    }
}

import SafariServices
import UIKit
import WebKit

final class WebViewController: UIViewController {
    static let gameURL = URL(string: "https://cs2web.playfan.online/")!
    static let storeURL = URL(string: "https://playfan.online/store/sektra")!

    private static let appBoundHosts: Set<String> = [
        "cs2web.playfan.online",
        "playfan.online",
        "live.playfan.online",
        "files.playfan.online",
        "assets.playfan.cloud"
    ]

    private let darkBackground = UIColor(red: 11 / 255.0, green: 13 / 255.0, blue: 16 / 255.0, alpha: 1.0)
    private let accentColor = UIColor(red: 242 / 255.0, green: 84 / 255.0, blue: 45 / 255.0, alpha: 1.0)

    private var webView: WKWebView!
    private var loadingView: UIView!
    private var errorOverlay: UIView!
    private var errorLabel: UILabel!
    private var toastLabel: UILabel!
    private var lastTerminationDate: Date?
    private var hasLoadedOnce = false

    override var prefersStatusBarHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation { .landscapeRight }
    override var shouldAutorotate: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = darkBackground

        configureWebView()
        configureLoadingOverlay()
        configureErrorOverlay()
        configureToastBanner()
        configureQuickMenuGesture()

        loadURL(Self.gameURL)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
        setNeedsStatusBarAppearanceUpdate()
    }

    func loadURL(_ url: URL) {
        hideErrorOverlay()
        let request = URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30)
        webView.load(request)
    }

    // MARK: - Setup

    private func configureWebView() {
        let contentController = WKUserContentController()
        let standaloneScript = WKUserScript(
            source: """
            (function() {
              try {
                if (!window.navigator.standalone) {
                  Object.defineProperty(window.navigator, 'standalone', {
                    get: function() { return true; },
                    configurable: true
                  });
                }
              } catch (_) {}
            })();
            """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        contentController.addUserScript(standaloneScript)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = .default()
        config.limitsNavigationsToAppBoundDomains = true
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.allowsAirPlayForMediaPlayback = false
        config.allowsPictureInPictureMediaPlayback = false
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences.preferredContentMode = .recommended

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.translatesAutoresizingMaskIntoConstraints = false
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.isOpaque = false
        wv.backgroundColor = darkBackground
        wv.scrollView.backgroundColor = darkBackground
        wv.scrollView.contentInsetAdjustmentBehavior = .never
        wv.scrollView.bounces = false
        wv.scrollView.alwaysBounceVertical = false
        wv.scrollView.alwaysBounceHorizontal = false
        wv.scrollView.showsVerticalScrollIndicator = false
        wv.scrollView.showsHorizontalScrollIndicator = false
        wv.allowsBackForwardNavigationGestures = false
        wv.allowsLinkPreview = false
        #if DEBUG
        wv.isInspectable = true
        #endif

        view.addSubview(wv)
        NSLayoutConstraint.activate([
            wv.topAnchor.constraint(equalTo: view.topAnchor),
            wv.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            wv.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        self.webView = wv
    }

    private func configureLoadingOverlay() {
        let overlay = UIView()
        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.backgroundColor = darkBackground

        let spinner = UIActivityIndicatorView(style: .large)
        spinner.color = .white
        spinner.startAnimating()

        let titleLabel = UILabel()
        titleLabel.text = "射界 SEKTRA"
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 22, weight: .bold)

        let subtitleLabel = UILabel()
        subtitleLabel.text = "正在连接游戏服务器…（三指静止长按 2 秒可呼出工具菜单）"
        subtitleLabel.textColor = UIColor(white: 1.0, alpha: 0.65)
        subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [spinner, titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        overlay.addSubview(stack)
        view.addSubview(overlay)

        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: overlay.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: overlay.trailingAnchor, constant: -32)
        ])

        self.loadingView = overlay
    }

    private func configureErrorOverlay() {
        let overlay = UIView()
        overlay.translatesAutoresizingMaskIntoConstraints = false
        overlay.backgroundColor = darkBackground
        overlay.isHidden = true

        let title = UILabel()
        title.text = "无法连接到射界"
        title.textColor = .white
        title.font = .systemFont(ofSize: 20, weight: .bold)

        let detail = UILabel()
        detail.textColor = UIColor(white: 1.0, alpha: 0.72)
        detail.font = .systemFont(ofSize: 14)
        detail.numberOfLines = 0
        detail.textAlignment = .center

        let retryButton = UIButton(type: .system)
        var retryConfig = UIButton.Configuration.filled()
        retryConfig.title = "重新连接"
        retryConfig.baseBackgroundColor = accentColor
        retryConfig.baseForegroundColor = .white
        retryConfig.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 24, bottom: 10, trailing: 24)
        retryConfig.cornerStyle = .capsule
        retryButton.configuration = retryConfig
        retryButton.addTarget(self, action: #selector(handleRetryTapped), for: .touchUpInside)

        let clearButton = UIButton(type: .system)
        var clearConfig = UIButton.Configuration.tinted()
        clearConfig.title = "清理缓存并重试"
        clearConfig.baseForegroundColor = .white
        clearConfig.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20)
        clearConfig.cornerStyle = .capsule
        clearButton.configuration = clearConfig
        clearButton.addTarget(self, action: #selector(handleClearCacheAndRetryTapped), for: .touchUpInside)

        let buttonRow = UIStackView(arrangedSubviews: [retryButton, clearButton])
        buttonRow.axis = .horizontal
        buttonRow.spacing = 12

        let stack = UIStackView(arrangedSubviews: [title, detail, buttonRow])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        overlay.addSubview(stack)
        view.addSubview(overlay)

        NSLayoutConstraint.activate([
            overlay.topAnchor.constraint(equalTo: view.topAnchor),
            overlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            overlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 420)
        ])

        self.errorOverlay = overlay
        self.errorLabel = detail
    }

    private func configureToastBanner() {
        let label = PaddingLabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.backgroundColor = UIColor(white: 0.12, alpha: 0.92)
        label.textColor = .white
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textAlignment = .center
        label.layer.cornerRadius = 16
        label.layer.masksToBounds = true
        label.alpha = 0

        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 14)
        ])

        self.toastLabel = label
    }

    private func configureQuickMenuGesture() {
        // 3 fingers held motionless for 2 seconds opens a native utility menu
        // without blocking or delaying multi-touch claw controls.
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleQuickMenuGesture(_:)))
        longPress.numberOfTouchesRequired = 3
        longPress.minimumPressDuration = 2.0
        longPress.allowableMovement = 12
        longPress.cancelsTouchesInView = false
        longPress.delaysTouchesBegan = false
        longPress.delaysTouchesEnded = false
        longPress.delegate = self
        view.addGestureRecognizer(longPress)
    }

    // MARK: - Actions & Helpers

    @objc private func handleRetryTapped() {
        if let currentURL = webView.url {
            loadURL(currentURL)
        } else {
            loadURL(Self.gameURL)
        }
    }

    @objc private func handleClearCacheAndRetryTapped() {
        clearWebCache(includeSessionData: false) { [weak self] in
            guard let self else { return }
            self.loadURL(Self.gameURL)
        }
    }

    @objc private func handleQuickMenuGesture(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began else { return }
        presentQuickMenu()
    }

    private func presentQuickMenu() {
        guard presentedViewController == nil else { return }

        let menu = UIAlertController(
            title: "射界工具菜单",
            message: "提示：若 iOS 对局容易内存重载，可在游戏设置内关闭其他玩家皮肤。",
            preferredStyle: .alert
        )
        menu.addAction(UIAlertAction(title: "刷新当前页面", style: .default) { [weak self] _ in
            self?.webView.reload()
        })
        menu.addAction(UIAlertAction(title: "返回射界大厅", style: .default) { [weak self] _ in
            self?.loadURL(Self.gameURL)
        })
        menu.addAction(UIAlertAction(title: "打开 PlayFan 商店页", style: .default) { [weak self] _ in
            self?.loadURL(Self.storeURL)
        })
        menu.addAction(UIAlertAction(title: "清理素材缓存（保留登录）", style: .destructive) { [weak self] _ in
            self?.clearWebCache(includeSessionData: false) {
                self?.showToast("缓存已清理，正在重新载入…")
                self?.loadURL(Self.gameURL)
            }
        })
        menu.addAction(UIAlertAction(title: "清除全部数据（含登录）", style: .destructive) { [weak self] _ in
            self?.clearWebCache(includeSessionData: true) {
                self?.showToast("已重置全部数据，正在重新载入…")
                self?.loadURL(Self.gameURL)
            }
        })
        menu.addAction(UIAlertAction(title: "取消", style: .cancel))

        present(menu, animated: true)
    }

    private func clearWebCache(includeSessionData: Bool, completion: @escaping () -> Void) {
        let types: Set<String>
        if includeSessionData {
            types = WKWebsiteDataStore.allWebsiteDataTypes()
        } else {
            types = [
                WKWebsiteDataTypeDiskCache,
                WKWebsiteDataTypeMemoryCache,
                WKWebsiteDataTypeFetchCache,
                WKWebsiteDataTypeServiceWorkerRegistrations
            ]
        }
        WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {
            DispatchQueue.main.async {
                completion()
            }
        }
    }

    private func hideLoadingOverlay() {
        guard !loadingView.isHidden else { return }
        UIView.animate(withDuration: 0.25) {
            self.loadingView.alpha = 0
        } completion: { _ in
            self.loadingView.isHidden = true
        }
    }

    private func showErrorOverlay(_ message: String) {
        hideLoadingOverlay()
        errorLabel.text = message
        errorOverlay.isHidden = false
    }

    private func hideErrorOverlay() {
        errorOverlay.isHidden = true
    }

    private func showToast(_ text: String) {
        toastLabel.text = text
        UIView.animate(withDuration: 0.2) {
            self.toastLabel.alpha = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            UIView.animate(withDuration: 0.3) {
                self?.toastLabel.alpha = 0
            }
        }
    }

    private func isAppBoundHost(_ host: String?) -> Bool {
        guard let normalized = host?.lowercased() else { return false }
        return Self.appBoundHosts.contains(normalized)
    }

    private func openExternalURL(_ url: URL) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return
        }
        let safariVC = SFSafariViewController(url: url)
        safariVC.preferredBarTintColor = darkBackground
        safariVC.preferredControlTintColor = accentColor
        safariVC.modalPresentationStyle = .pageSheet
        if presentedViewController == nil {
            present(safariVC, animated: true)
        } else {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    private func presentAlertSafely(_ alert: UIAlertController, fallback: @escaping () -> Void) {
        if presentedViewController == nil {
            present(alert, animated: true)
        } else {
            fallback()
        }
    }
}

// MARK: - UIGestureRecognizerDelegate

extension WebViewController: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

// MARK: - WKNavigationDelegate

extension WebViewController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "about" || scheme == "blob" || scheme == "data" {
            decisionHandler(.allow)
            return
        }

        if scheme != "http" && scheme != "https" {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        if navigationAction.targetFrame == nil {
            if isAppBoundHost(url.host) {
                webView.load(navigationAction.request)
            } else {
                openExternalURL(url)
            }
            decisionHandler(.cancel)
            return
        }

        if navigationAction.targetFrame?.isMainFrame == true && !isAppBoundHost(url.host) {
            openExternalURL(url)
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        hideErrorOverlay()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.hideLoadingOverlay()
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        hasLoadedOnce = true
        hideLoadingOverlay()
        hideErrorOverlay()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error, isProvisional: true)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleNavigationError(error, isProvisional: false)
    }

    private func handleNavigationError(_ error: Error, isProvisional: Bool) {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
            return
        }
        guard isProvisional || !hasLoadedOnce else { return }
        showErrorOverlay("请检查网络连接后重试。\n(\(nsError.localizedDescription))")
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        let now = Date()
        if let last = lastTerminationDate, now.timeIntervalSince(last) < 10 {
            let alert = UIAlertController(
                title: "网页进程因内存不足中断",
                message: "建议先清理后台应用，并在游戏设置里关闭其他玩家皮肤后再试。",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "重新加载", style: .default) { [weak self] _ in
                self?.webView.reload()
            })
            alert.addAction(UIAlertAction(title: "清理缓存并重载", style: .destructive) { [weak self] _ in
                self?.clearWebCache(includeSessionData: false) {
                    self?.loadURL(Self.gameURL)
                }
            })
            presentAlertSafely(alert) { [weak self] in
                self?.webView.reload()
            }
            return
        }

        lastTerminationDate = now
        showToast("内存回收，正在自动重新载入…")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.webView.reload()
        }
    }
}

// MARK: - WKUIDelegate

extension WebViewController: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            if isAppBoundHost(url.host) {
                webView.load(navigationAction.request)
            } else {
                openExternalURL(url)
            }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        if isAppBoundHost(origin.host) && type == .microphone {
            decisionHandler(.grant)
        } else {
            decisionHandler(.prompt)
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = UIAlertController(title: "射界", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
            completionHandler()
        })
        presentAlertSafely(alert, fallback: completionHandler)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = UIAlertController(title: "射界", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
            completionHandler(false)
        })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
            completionHandler(true)
        })
        presentAlertSafely(alert) { completionHandler(false) }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        let alert = UIAlertController(title: "射界", message: prompt, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
            completionHandler(nil)
        })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        presentAlertSafely(alert) { completionHandler(nil) }
    }
}

// MARK: - PaddingLabel

private final class PaddingLabel: UILabel {
    private let insets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(
            width: size.width + insets.left + insets.right,
            height: size.height + insets.top + insets.bottom
        )
    }
}

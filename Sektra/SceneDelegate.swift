import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private weak var webViewController: WebViewController?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let rootVC = WebViewController()
        self.webViewController = rootVC

        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = UIColor(red: 11 / 255.0, green: 13 / 255.0, blue: 16 / 255.0, alpha: 1.0)
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = rootVC
        window.makeKeyAndVisible()
        self.window = window

        if let incomingURL = connectionOptions.urlContexts.first?.url {
            handleDeepLink(incomingURL)
        }
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let incomingURL = URLContexts.first?.url else { return }
        handleDeepLink(incomingURL)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func sceneWillResignActive(_ scene: UIScene) {
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "sektra" else { return }
        if url.host?.lowercased() == "store" {
            webViewController?.loadURL(WebViewController.storeURL)
        } else {
            webViewController?.loadURL(WebViewController.gameURL)
        }
    }
}

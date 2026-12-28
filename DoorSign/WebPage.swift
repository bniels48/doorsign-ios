import SwiftUI
import UIKit
import WebKit

/// One page of the sign's web interface.
struct WebPage: UIViewControllerRepresentable {
    let url: URL
    let onChangeServer: () -> Void
    var isDisplay = false                   // the live copy of the sign: no scrolling, a tap is reported to the app
    var onTap: () -> Void = {}

    func makeUIViewController(context: Context) -> WebPageController {
        WebPageController(url: url, onChangeServer: onChangeServer, isDisplay: isDisplay, onTap: onTap)
    }

    func updateUIViewController(_ controller: WebPageController, context: Context) {}
}

final class WebPageController: UIViewController, WKNavigationDelegate, WKUIDelegate, UIGestureRecognizerDelegate {
    private let startURL: URL
    private let onChangeServer: () -> Void
    private let isDisplay: Bool
    private let onTap: () -> Void
    private var webView: WKWebView!
    private let refresh = UIRefreshControl()
    private let errorView = UIStackView()
    private let errorLabel = UILabel()

    static let background = UIColor(red: 0x14 / 255, green: 0x16 / 255, blue: 0x1a / 255, alpha: 1)

    init(url: URL, onChangeServer: @escaping () -> Void, isDisplay: Bool, onTap: @escaping () -> Void) {
        self.startURL = url
        self.onChangeServer = onChangeServer
        self.isDisplay = isDisplay
        self.onTap = onTap
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Self.background

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        // Lets the sign's pages know they are inside the app.
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
        config.applicationNameForUserAgent = "DoorSigniOS/\(version)"

        // No zooming. Without this, iOS zooms in on every text field with small
        // text and stays there. WKWebView honors these limits; Safari ignores them.
        config.ignoresViewportScaleLimits = false
        config.userContentController.addUserScript(WKUserScript(source: """
            (function () {
              var meta = document.querySelector('meta[name="viewport"]');
              if (!meta) {
                meta = document.createElement('meta');
                meta.name = 'viewport';
                document.head.appendChild(meta);
              }
              meta.content = 'width=device-width, initial-scale=1, minimum-scale=1, maximum-scale=1, user-scalable=no';
              // The tab bar replaces the links between pages.
              var style = document.createElement('style');
              style.textContent = 'a[href="/"], a[href="/config"], a[href="/themes"], a[href="/view"] { display: none !important; }';
              document.head.appendChild(style);
            })();
            """, injectionTime: .atDocumentEnd, forMainFrameOnly: true))

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = Self.background
        webView.scrollView.backgroundColor = Self.background
        webView.scrollView.contentInsetAdjustmentBehavior = .always      // scroll clear of the tab bar
        webView.translatesAutoresizingMaskIntoConstraints = false
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        view.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: isDisplay ? view.safeAreaLayoutGuide.bottomAnchor : view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])

        // Pull down to reload (not on the display, which refreshes itself).
        refresh.tintColor = UIColor(named: "AccentColor")
        refresh.addTarget(self, action: #selector(reload), for: .valueChanged)
        if isDisplay {
            webView.scrollView.isScrollEnabled = false
            view.backgroundColor = .black
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
            tap.delegate = self
            webView.addGestureRecognizer(tap)
        } else {
            webView.scrollView.refreshControl = refresh
        }

        // Two-finger long press: app menu (reload, change server).
        let press = UILongPressGestureRecognizer(target: self, action: #selector(showMenu(_:)))
        press.numberOfTouchesRequired = 2
        webView.addGestureRecognizer(press)

        buildErrorView()
        webView.load(URLRequest(url: startURL))
    }

    @objc private func tapped() { if errorView.isHidden { onTap() } }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    @objc private func reload() {
        errorView.isHidden = true
        if webView.url == nil { webView.load(URLRequest(url: startURL)) } else { webView.reload() }
    }

    @objc private func showMenu(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let sheet = UIAlertController(title: "Door Sign", message: startURL.host, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Reload", style: .default) { [weak self] _ in self?.reload() })
        sheet.addAction(UIAlertAction(title: "Change address", style: .destructive) { [weak self] _ in self?.onChangeServer() })
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        sheet.popoverPresentationController?.sourceView = webView
        sheet.popoverPresentationController?.sourceRect = CGRect(origin: gesture.location(in: webView), size: .zero)
        present(sheet, animated: true)
    }

    // MARK: Error screen

    private func buildErrorView() {
        errorView.axis = .vertical
        errorView.spacing = 14
        errorView.alignment = .fill
        errorView.isHidden = true
        errorView.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel()
        title.text = "Can't reach the sign"
        title.font = .boldSystemFont(ofSize: 24)
        title.textColor = .white
        errorLabel.numberOfLines = 0
        errorLabel.textColor = .lightGray
        errorLabel.font = .preferredFont(forTextStyle: .body)

        var retryConfig = UIButton.Configuration.filled()
        retryConfig.title = "Try again"
        retryConfig.baseBackgroundColor = UIColor(named: "AccentColor")
        retryConfig.baseForegroundColor = .black
        let retry = UIButton(configuration: retryConfig, primaryAction: UIAction { [weak self] _ in self?.reload() })

        var changeConfig = UIButton.Configuration.bordered()
        changeConfig.title = "Change address"
        let change = UIButton(configuration: changeConfig, primaryAction: UIAction { [weak self] _ in self?.onChangeServer() })

        [title, errorLabel, retry, change].forEach(errorView.addArrangedSubview)
        view.addSubview(errorView)
        NSLayoutConstraint.activate([
            errorView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            errorView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor, constant: 12),
            errorView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor, constant: -12),
        ])
    }

    private func showError(_ error: Error) {
        let code = (error as NSError).code
        if code == NSURLErrorCancelled { return }
        errorLabel.text = "\(startURL.host ?? "The sign") did not answer: \(error.localizedDescription)\n\nAway from home, connect to your home network's VPN first."
        errorView.isHidden = false
        view.bringSubviewToFront(errorView)
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        refresh.endRefreshing()
        errorView.isHidden = true
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        refresh.endRefreshing()
        showError(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        refresh.endRefreshing()
        showError(error)
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // Links to other sites open in Safari; the sign's pages stay here.
        if let url = action.request.url, action.navigationType == .linkActivated, let host = url.host, host != startURL.host,
           url.scheme == "http" || url.scheme == "https" {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    // MARK: WKUIDelegate: the pages ask before removing things

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            if url.host == startURL.host { webView.load(action.request) } else { UIApplication.shared.open(url) }
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presentPanel(alert) { completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        presentPanel(alert) { completionHandler(false) }
    }

    /// Present a JavaScript panel, or answer it at once if nothing can be shown,
    /// because WebKit waits for every completion handler.
    private func presentPanel(_ alert: UIAlertController, fallback: () -> Void) {
        let top = topController()
        guard top.view.window != nil, !(top is UIAlertController) else { fallback(); return }
        top.present(alert, animated: true)
    }

    private func topController() -> UIViewController {
        var top: UIViewController = self
        while let next = top.presentedViewController { top = next }
        return top
    }
}

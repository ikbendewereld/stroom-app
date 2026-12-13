import SwiftUI
import WebKit

/// Toont de gedeelde YouTube-speler in de interface.
struct PlayerSurface: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.black.cgColor
        attach(to: container)
        return container
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if webView.superview !== nsView { attach(to: nsView) }
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: ()) {
        // De speler blijft bestaan (en spelen) als dit stukje scherm verdwijnt.
        for sub in nsView.subviews where sub is WKWebView { sub.removeFromSuperview() }
    }

    private func attach(to container: NSView) {
        webView.removeFromSuperview()
        webView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }
}

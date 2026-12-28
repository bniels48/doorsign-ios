import SwiftUI

@main
struct DoorSignApp: App {
    @AppStorage(ServerStore.key) private var server = ""

    var body: some Scene {
        WindowGroup {
            Group {
                if let url = ServerStore.url(from: server) {
                    SignTabs(server: url, onChangeServer: { server = "" }).id(url)
                } else {
                    ServerSetupView(server: $server)
                }
            }
            .background(Color("LaunchBackground").ignoresSafeArea())
            .preferredColorScheme(.dark)
            .tint(Color("AccentColor"))
        }
    }
}

/// One tab per page of the sign. Each keeps its own web view, so half-typed settings survive a trip to another tab.
struct SignTabs: View {
    let server: URL
    let onChangeServer: () -> Void
    @AppStorage("tab") private var tab = 0      // open where you left off

    var body: some View {
        TabView(selection: $tab) {
            page("/").tabItem { Label("Control", systemImage: "dot.radiowaves.left.and.right") }.tag(0)
            page("/themes").tabItem { Label("Themes", systemImage: "paintpalette") }.tag(1)
            page("/config").tabItem { Label("Settings", systemImage: "gearshape") }.tag(2)
        }
    }

    private func page(_ path: String) -> some View {
        WebPage(url: server.appendingPathComponent(path), onChangeServer: onChangeServer)
            .ignoresSafeArea(.container, edges: .bottom)
            .background(Color("LaunchBackground").ignoresSafeArea())
    }
}

/// The sign's address, kept in UserDefaults.
enum ServerStore {
    static let key = "serverAddress"

    /// Accepts "doorsign.local", "192.168.1.50:8080" or a full http(s) URL and returns the sign's base URL.
    static func url(from text: String) -> URL? {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if !value.lowercased().hasPrefix("http://") && !value.lowercased().hasPrefix("https://") {
            value = "http://" + value
        }
        guard var parts = URLComponents(string: value), let host = parts.host, !host.isEmpty else { return nil }
        parts.path = ""
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }
}

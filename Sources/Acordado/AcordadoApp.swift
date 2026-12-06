import SwiftUI

@main
struct AcordadoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // O app não tem janelas: tudo acontece no ícone da barra de menus,
        // criado pelo AppDelegate. O SwiftUI só exige que exista uma cena.
        Settings {
            EmptyView()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = StatusItemController(keepAwake: .shared)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            KeepAwake.shared.handle(url)
        }
    }
}

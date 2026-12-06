import ServiceManagement
import SwiftUI

@main
struct AcordadoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var keepAwake = KeepAwake.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContent(keepAwake: keepAwake)
        } label: {
            Image(systemName: keepAwake.isOn ? "cup.and.saucer.fill" : "cup.and.saucer")
                .accessibilityLabel(keepAwake.isOn ? "Acordado: ligado" : "Acordado: desligado")
        }
        .menuBarExtraStyle(.menu)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            KeepAwake.shared.handle(url)
        }
    }
}

private struct MenuContent: View {
    let keepAwake: KeepAwake
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    private static let presets: [(label: String, minutes: Int)] = [
        ("30 minutos", 30),
        ("1 hora", 60),
        ("2 horas", 120),
        ("4 horas", 240),
    ]

    var body: some View {
        Toggle("Manter o Mac acordado", isOn: Binding(
            get: { keepAwake.isOn },
            set: { $0 ? keepAwake.turnOn() : keepAwake.turnOff() }
        ))

        if let endsAt = keepAwake.endsAt {
            Text("Desliga às \(endsAt.formatted(date: .omitted, time: .shortened))")
        }

        Menu("Ligar por") {
            ForEach(Self.presets, id: \.minutes) { preset in
                Button(preset.label) {
                    keepAwake.turnOn(for: .seconds(preset.minutes * 60))
                }
            }
        }

        Divider()

        Toggle("Abrir ao iniciar sessão", isOn: Binding(
            get: { opensAtLogin },
            set: { setOpensAtLogin($0) }
        ))

        Divider()

        Button("Sair") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func setOpensAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Acordado: não foi possível alterar o item de início de sessão: \(error)")
        }
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}

import AppKit
import ServiceManagement

/// O ícone na barra de menus. Clique liga ou desliga; botão direito
/// (ou Control-clique, ou Option-clique) abre o menu de opções.
///
/// É AppKit puro porque o `MenuBarExtra` do SwiftUI sempre abre um menu
/// no clique e não deixa tratar o clique direto no ícone.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let keepAwake: KeepAwake

    private static let presets: [(label: String, minutes: Int)] = [
        ("30 minutos", 30),
        ("1 hora", 60),
        ("2 horas", 120),
        ("4 horas", 240),
    ]

    init(keepAwake: KeepAwake) {
        self.keepAwake = keepAwake
        super.init()

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(clicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        keepAwake.onChange = { [weak self] in self?.refresh() }
        refresh()
    }

    // MARK: - Ícone

    private func refresh() {
        guard let button = statusItem.button else { return }

        let symbol = keepAwake.isOn ? "cup.and.saucer.fill" : "cup.and.saucer"
        let description = keepAwake.isOn ? "Acordado: ligado" : "Acordado: desligado"
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)

        if let endsAt = keepAwake.endsAt {
            let time = endsAt.formatted(date: .omitted, time: .shortened)
            button.toolTip = "Ligado até \(time). Clique para desligar; botão direito para opções."
        } else if keepAwake.isOn {
            button.toolTip = "Ligado. Clique para desligar; botão direito para opções."
        } else {
            button.toolTip = "Desligado. Clique para ligar; botão direito para opções."
        }
    }

    // MARK: - Cliques

    @objc private func clicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
            || event?.modifierFlags.contains(.option) == true

        if wantsMenu {
            showMenu()
        } else {
            keepAwake.toggle()
        }
    }

    /// Com um menu atribuído, o item deixa de mandar o clique para cá.
    /// Por isso o menu só fica atribuído enquanto está aberto.
    private func showMenu() {
        statusItem.menu = makeMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()

        let toggle = item("Manter o Mac acordado", #selector(toggleKeepAwake))
        toggle.state = keepAwake.isOn ? .on : .off
        menu.addItem(toggle)

        if let endsAt = keepAwake.endsAt {
            let time = endsAt.formatted(date: .omitted, time: .shortened)
            menu.addItem(NSMenuItem(title: "Desliga às \(time)", action: nil, keyEquivalent: ""))
        }

        let timed = NSMenuItem(title: "Ligar por", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for preset in Self.presets {
            let entry = item(preset.label, #selector(turnOnForPreset(_:)))
            entry.tag = preset.minutes
            submenu.addItem(entry)
        }
        timed.submenu = submenu
        menu.addItem(timed)

        menu.addItem(.separator())

        let login = item("Abrir ao iniciar sessão", #selector(toggleOpensAtLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())

        menu.addItem(item("Sair", #selector(quit), key: "q"))

        return menu
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func toggleKeepAwake() {
        keepAwake.toggle()
    }

    @objc private func turnOnForPreset(_ sender: NSMenuItem) {
        keepAwake.turnOn(for: .seconds(sender.tag * 60))
    }

    @objc private func toggleOpensAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Acordado: não foi possível alterar o item de início de sessão: \(error)")
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}

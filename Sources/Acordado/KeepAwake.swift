import Foundation
import IOKit.pwr_mgt

/// Mantém o Mac acordado com as mesmas travas do `caffeinate -dims`,
/// só que direto no IOKit, sem processo filho.
@MainActor
final class KeepAwake {
    static let shared = KeepAwake()

    private(set) var isOn = false
    /// Hora em que desliga sozinho; `nil` quando está ligado sem prazo.
    private(set) var endsAt: Date?

    /// Chamado sempre que o estado muda, para o ícone se atualizar.
    var onChange: (() -> Void)?

    private var assertions: [IOPMAssertionID] = []
    private var timer: Task<Void, Never>?

    /// Equivalentes às flags do caffeinate: -d, -i, -m, -s.
    /// A última (-s) só vale com o Mac na tomada, igual ao caffeinate.
    private static let assertionTypes = [
        "PreventUserIdleDisplaySleep",
        "PreventUserIdleSystemSleep",
        "PreventDiskIdle",
        "PreventSystemSleep",
    ]

    func turnOn(for duration: Duration? = nil) {
        if assertions.isEmpty {
            for type in Self.assertionTypes {
                var id = IOPMAssertionID(0)
                let result = IOPMAssertionCreateWithName(
                    type as CFString,
                    IOPMAssertionLevel(kIOPMAssertionLevelOn),
                    "Acordado: mantendo o Mac acordado" as CFString,
                    &id
                )
                if result == kIOReturnSuccess {
                    assertions.append(id)
                }
            }
        }

        timer?.cancel()
        timer = nil
        endsAt = nil

        if let duration, !assertions.isEmpty {
            endsAt = Date.now.addingTimeInterval(TimeInterval(duration.components.seconds))
            timer = Task {
                try? await Task.sleep(for: duration)
                guard !Task.isCancelled else { return }
                self.turnOff()
            }
        }

        isOn = !assertions.isEmpty
        onChange?()
    }

    func turnOff() {
        timer?.cancel()
        timer = nil
        endsAt = nil
        for id in assertions {
            IOPMAssertionRelease(id)
        }
        assertions.removeAll()
        isOn = false
        onChange?()
    }

    func toggle() {
        if isOn { turnOff() } else { turnOn() }
    }

    /// Controle pelo terminal: `acordado://on`, `acordado://off`,
    /// `acordado://toggle` e `acordado://on?minutes=60`.
    func handle(_ url: URL) {
        switch url.host() {
        case "on":
            let minutes = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first { $0.name == "minutes" }
                .flatMap { $0.value }
                .flatMap { Int($0) }
            if let minutes, minutes > 0 {
                turnOn(for: .seconds(minutes * 60))
            } else {
                turnOn()
            }
        case "off":
            turnOff()
        case "toggle":
            toggle()
        default:
            break
        }
    }
}

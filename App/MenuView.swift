import ServiceManagement
import SwiftUI

struct MenuView: View {
    @ObservedObject var locker: KeyboardLocker
    /// True for the standalone window, false for the menu bar dropdown.
    var isWindow = false
    @AppStorage("lockSeconds") private var seconds: Double = 30
    @ObservedObject private var loginItem = LoginItem.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("KeyLock").font(.headline)
                Text("Lock the keyboard while you clean it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 4) {
                HStack {
                    Text("Duration")
                    Spacer()
                    Text("\(Int(seconds)) s").monospacedDigit().foregroundStyle(.secondary)
                }
                Slider(value: $seconds, in: 10...Double(KeyboardLocker.maxSeconds), step: 5)
            }

            Button {
                locker.lock(seconds: Int(seconds))
            } label: {
                Label("Lock keyboard", systemImage: "lock.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(locker.isLocked)

            Divider()

            Toggle("Open at login", isOn: Binding(
                get: { loginItem.isEnabled },
                set: { loginItem.setEnabled($0) }
            ))

            if isWindow {
                Label("KeyLock lives in the menu bar (keyboard icon at the top of the screen). You can close this window.",
                      systemImage: "menubar.arrow.up.rectangle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Text(appVersion.map { "v\($0)" } ?? "").font(.caption).foregroundStyle(.tertiary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(16)
        .frame(width: 280)
        .onAppear { loginItem.refresh() }
    }

    private var appVersion: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}

/// "Open at login", using the standard macOS login item API (no permission needed).
final class LoginItem: ObservableObject {
    static let shared = LoginItem()

    @Published private(set) var isEnabled = SMAppService.mainApp.status == .enabled

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Leave the switch showing the real state.
        }
        refresh()
    }
}

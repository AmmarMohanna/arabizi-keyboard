import AppKit
import Carbon
import SwiftUI

@MainActor
final class Setup: ObservableObject {
    enum Step { case welcome, copying, approval, settings, done, failed }
    @Published var step = Step.welcome
    @Published var error = ""
    let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Input Methods")
    var installed: Bool { FileManager.default.fileExists(atPath: folder.appendingPathComponent("ArabiziIME.app").path) }

    func install() {
        guard step == .welcome || step == .failed else { return }
        guard let archive = Bundle.main.url(forResource: "Keyboard", withExtension: "zip"),
              let digest = Bundle.main.object(forInfoDictionaryKey: "KeyboardSHA256") as? String else {
            error = InstallError.damaged.localizedDescription
            step = .failed
            return
        }
        let package = KeyboardPackage(archive: archive, digest: digest, folder: folder)
        step = .copying
        Task {
            do {
                try await Task.detached(priority: .userInitiated) { try package.install() }.value
                for app in NSRunningApplication.runningApplications(withBundleIdentifier: KeyboardPackage.identifier)
                    where app.bundleURL?.standardizedFileURL.path == package.destination.path {
                    app.terminate()
                }
                await enable(package.destination)
            } catch {
                self.error = error.localizedDescription
                step = .failed
            }
        }
    }

    private func sources() -> [TISInputSource] {
        let filter = [kTISPropertyBundleID as String: KeyboardPackage.identifier] as CFDictionary
        return TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource] ?? []
    }

    private func flag(_ source: TISInputSource, _ key: CFString) -> Bool {
        guard let raw = TISGetInputSourceProperty(source, key) else { return false }
        return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(raw).takeUnretainedValue())
    }

    private var enabled: Bool {
        sources().contains { flag($0, kTISPropertyInputSourceIsSelectCapable) && flag($0, kTISPropertyInputSourceIsEnabled) }
    }

    private func enable(_ app: URL) async {
        let status = TISRegisterInputSource(app as CFURL)
        if enabled { step = .done; return }
        step = .approval
        if status == noErr {
            for source in sources() where !flag(source, kTISPropertyInputSourceIsEnabled) {
                TISEnableInputSource(source)
            }
        } else {
            step = .settings
        }
        for tick in 0..<240 {
            if enabled { step = .done; return }
            if tick == 16 { step = .settings }
            try? await Task.sleep(for: .milliseconds(500))
        }
        step = .settings
    }

    func openSettings() {
        if enabled { step = .done; return }
        step = .settings
        if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}

struct InstallerView: View {
    @ObservedObject var setup: Setup

    private var heading: String {
        switch setup.step {
        case .welcome: return setup.installed ? "Update Harfi" : "Install Harfi"
        case .copying: return "Installing Harfi"
        case .approval: return "Allow Harfi"
        case .settings: return "Add Harfi to your keyboards"
        case .done: return "Harfi is ready"
        case .failed: return "Couldn’t install Harfi"
        }
    }

    private var message: String {
        switch setup.step {
        case .welcome: return setup.installed
            ? "Replace the keyboard and its offline model. Your settings and saved words stay on this Mac."
            : "Type in Arabizi and press Return to convert it to Arabic. Everything runs on your Mac."
        case .copying: return "Checking the keyboard and copying the offline model to your Mac."
        case .approval: return "Click Allow when macOS asks to add the Harfi keyboard."
        case .settings: return "In Keyboard settings, click Edit next to Input Sources. Click + and choose Arabic → Harfi → Add."
        case .done: return "Press Control–Space to switch to Harfi. Type kifak and press Return."
        case .failed: return setup.error
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 92, height: 92)
                .accessibilityHidden(true)
            Text(heading).font(.system(size: 24, weight: .semibold)).padding(.top, 10)
            Text(message).multilineTextAlignment(.center).lineSpacing(3)
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                .frame(width: 322).padding(.top, 10)
            Spacer()
            switch setup.step {
            case .welcome, .done:
                HStack(spacing: 18) {
                    Text("kifak").font(.system(size: 20, weight: .medium))
                    Image(systemName: "arrow.right").foregroundStyle(.secondary).font(.body)
                    Text("كيفك").font(.system(size: 24, weight: .medium))
                }.accessibilityElement(children: .combine)
            case .copying, .approval:
                ProgressView().controlSize(.small)
            case .failed:
                Image(systemName: "exclamationmark.triangle").font(.title2).foregroundStyle(.orange)
            case .settings:
                Text("If Harfi is missing, log out and back in once.").foregroundStyle(.secondary)
            }
            Spacer()
            Group {
                switch setup.step {
                case .welcome, .failed:
                    Button(action: setup.install) {
                        Text(setup.step == .failed ? "Try Again" : (setup.installed ? "Update" : "Install")).frame(width: 154)
                    }
                case .done:
                    Button("Done") { NSApp.terminate(nil) }.frame(minWidth: 154)
                case .settings, .approval:
                    Button("Open Keyboard Settings", action: setup.openSettings)
                case .copying:
                    Text("Keep this window open.").foregroundStyle(.secondary)
                }
            }.controlSize(.large).buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
        }
        .padding(.top, 6).padding(.bottom, 32).frame(width: 418, height: 360)
    }
}

@MainActor
final class InstallerDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let setup = Setup()
    var window: NSWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(contentViewController: NSHostingController(rootView: InstallerView(setup: setup)))
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.title = "Install Harfi"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { setup.step != .copying }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        setup.step == .copying ? .terminateCancel : .terminateNow
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = InstallerDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
let menu = NSMenu()
let submenu = NSMenu()
submenu.addItem(withTitle: "Quit Install Harfi", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
let appItem = NSMenuItem()
appItem.submenu = submenu
menu.addItem(appItem)
app.mainMenu = menu
app.run()

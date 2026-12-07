// DeskAgentApp.swift
// Background app without a Dock icon (LSUIElement): holds the Bluetooth connection to the desk
// and runs the commands the widget sends.

import SwiftUI
import Combine
import ServiceManagement

@main
struct DeskAgentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { Settings { EmptyView() } }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let desk: DeskController
    private let sleepGuard = SleepGuard()
    private var stateObserver: AnyCancellable?

    override init() {
        // The desk name can be passed at launch: open -a "IKEA table widget" --args -deskName "Desk 1234"
        // (the argument ends up in UserDefaults.standard). Otherwise it comes from the widget settings.
        if let n = UserDefaults.standard.string(forKey: "deskName")?
            .trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            SharedState.deskName = n
        }
        desk = DeskController()
        super.init()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        // Launch at login.
        try? SMAppService.mainApp.register()

        // Until we connect to the desk, the widget must show "no connection", not a stale state.
        SharedState.publish(heightCm: nil, connected: false, moving: false, force: true)
        SharedState.heartbeat()
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            SharedState.heartbeat()
        }

        // Connected to the desk = at the office: keep the Mac awake until the connection is lost.
        stateObserver = desk.$state.removeDuplicates().sink { [weak self] _ in
            Task { @MainActor in self?.updateSleepGuard() }
        }

        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(), observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let me = Unmanaged<AppDelegate>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in me.handleCommand() }
            },
            SharedState.commandNotification, nil, .deliverImmediately)
    }

    private var heartbeatTimer: Timer?

    func applicationWillTerminate(_ n: Notification) {
        desk.stop()
        sleepGuard.allowSleep()
        SharedState.setDetail(nil)
        SharedState.defaults.set(0, forKey: "heartbeat")
        SharedState.publish(heightCm: nil, connected: false, moving: false, force: true)
    }

    private func updateSleepGuard() {
        if desk.state == .connected && SharedState.keepAwakeWhenConnected {
            sleepGuard.preventSleep(reason: "Connected to \(SharedState.deskName): at the office")
        } else {
            sleepGuard.allowSleep()
        }
    }

    private func handleCommand() {
        guard let (cmd, value) = SharedState.takeCommand() else { return }
        switch cmd {
        case .config:   desk.reconfigure(); return
        case .settings: updateSleepGuard(); return
        default: break
        }
        guard desk.state == .connected else { return }   // without a connection, buttons are ignored
        switch cmd {
        case .config, .settings: break
        case .up:     desk.isMoving ? desk.stop() : desk.nudge(byCm: SharedState.stepCm)
        case .down:   desk.isMoving ? desk.stop() : desk.nudge(byCm: -SharedState.stepCm)
        case .stop:   desk.stop()
        case .preset: desk.isMoving ? desk.stop() : desk.move(toCm: value)
        }
    }
}

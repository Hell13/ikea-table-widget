// SharedState.swift
// Data shared by the agent app and the widget (App Group), plus the widget → agent command channel.

import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

enum DeskCommand: String {
    case up, down, stop, preset
    case config     // the desk name changed in the widget settings
    case settings   // another widget setting changed (e.g. "keep Mac awake"); no reconnect needed
}

enum SharedState {
    /// The group ID comes from Info.plist (where it is $(TeamIdentifierPrefix)desk-widget).
    static let appGroup: String =
        Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? "desk-widget"
    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    /// Darwin notifications are allowed in the sandbox and reach the agent from the widget.
    static let commandNotification = "com.deskwidget.command" as CFString

    // MARK: Desk state (written by the agent, read by the widget)

    private static var lastPublished: (Double?, Bool, Bool)?

    /// force: write and reload the widget even if nothing changed
    /// (agent start and exit).
    static func publish(heightCm: Double?, connected: Bool, moving: Bool, force: Bool = false) {
        let rounded = heightCm.map { ($0 * 2).rounded() / 2 }
        if !force, let l = lastPublished, l.0 == rounded, l.1 == connected, l.2 == moving { return }
        lastPublished = (rounded, connected, moving)
        let d = defaults
        if let rounded { d.set(rounded, forKey: "heightCm") }
        d.set(connected, forKey: "connected")
        d.set(moving, forKey: "moving")
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    static var heightCm: Double? { defaults.object(forKey: "heightCm") as? Double }
    static var connected: Bool { defaults.bool(forKey: "connected") }
    static var moving: Bool { defaults.bool(forKey: "moving") }

    // MARK: Agent heartbeat and status detail

    /// The agent writes a timestamp once a minute (without reloading the widget).
    static func heartbeat() { defaults.set(Date().timeIntervalSince1970, forKey: "heartbeat") }
    /// A heartbeat older than 3 minutes means the agent is not running.
    static var agentAlive: Bool {
        let t = defaults.double(forKey: "heartbeat")
        return t > 0 && Date().timeIntervalSince1970 - t < 180
    }

    /// Short explanation of why there is no connection ("Bluetooth is off", "Looking for desk…").
    static var detail: String? { defaults.string(forKey: "detail") }
    static func setDetail(_ text: String?) {
        let d = defaults
        guard d.string(forKey: "detail") != text else { return }
        d.set(text, forKey: "detail")
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    // MARK: Commands (written by the widget, read by the agent)

    static func send(_ cmd: DeskCommand, valueCm: Double = 0) {
        let d = defaults
        d.set(cmd.rawValue, forKey: "cmd")
        d.set(valueCm, forKey: "cmdValue")
        d.set(Date().timeIntervalSince1970, forKey: "cmdTime")
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName(commandNotification), nil, nil, true)
    }

    static func takeCommand() -> (DeskCommand, Double)? {
        let d = defaults
        guard let raw = d.string(forKey: "cmd"), let cmd = DeskCommand(rawValue: raw),
              Date().timeIntervalSince1970 - d.double(forKey: "cmdTime") < 10 else { return nil }
        d.removeObject(forKey: "cmd")
        return (cmd, d.double(forKey: "cmdValue"))
    }

    // MARK: Settings

    /// Your desk's name as the IKEA app shows it ("Desk 1234").
    /// Set in the widget settings; the agent connects only to this desk.
    static var deskName: String {
        get { defaults.string(forKey: "deskName") ?? "" }
        set { defaults.set(newValue, forKey: "deskName") }
    }

    /// Step of the ▲/▼ buttons in the widget.
    static var stepCm: Double {
        get { (defaults.object(forKey: "stepCm") as? Double) ?? 5 }
        set { defaults.set(newValue, forKey: "stepCm") }
    }

    /// Keep the Mac from idle-sleeping while it is connected to the desk
    /// (connected = at the office). On by default; toggled in the widget settings.
    static var keepAwakeWhenConnected: Bool {
        get { (defaults.object(forKey: "keepAwakeWhenConnected") as? Bool) ?? true }
        set { defaults.set(newValue, forKey: "keepAwakeWhenConnected") }
    }
}

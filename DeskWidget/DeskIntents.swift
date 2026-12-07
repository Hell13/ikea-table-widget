// DeskIntents.swift
// Widget buttons (App Intents) and widget settings (height presets, desk name, options).

import AppIntents
import WidgetKit

struct NudgeUpIntent: AppIntent {
    static var title: LocalizedStringResource = "Raise desk"
    func perform() async throws -> some IntentResult { SharedState.send(.up); return .result() }
}

struct NudgeDownIntent: AppIntent {
    static var title: LocalizedStringResource = "Lower desk"
    func perform() async throws -> some IntentResult { SharedState.send(.down); return .result() }
}

struct StopIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop desk"
    func perform() async throws -> some IntentResult { SharedState.send(.stop); return .result() }
}

struct GoToPresetIntent: AppIntent {
    static var title: LocalizedStringResource = "Move desk to height"
    @Parameter(title: "Height, cm") var heightCm: Double
    init() {}
    init(heightCm: Double) { self.heightCm = heightCm }
    func perform() async throws -> some IntentResult {
        SharedState.send(.preset, valueCm: heightCm); return .result()
    }
}

/// "Edit Widget" → saved positions and options are set here.
struct DeskWidgetConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Desk settings"
    static var description = IntentDescription("Saved heights for the widget buttons and other options.")

    @Parameter(title: "Desk name (as in the IKEA app, e.g. Desk 1234)", default: "")
    var deskName: String
    @Parameter(title: "Standing, cm", default: 112) var standCm: Double
    @Parameter(title: "Sitting, cm", default: 72.5) var sitCm: Double
    @Parameter(title: "Third position, cm (0 = hide)", default: 0) var thirdCm: Double
    @Parameter(title: "▲/▼ step, cm", default: 5) var stepCm: Double
    @Parameter(title: "Keep Mac awake while connected to the desk", default: true) var keepAwake: Bool
}

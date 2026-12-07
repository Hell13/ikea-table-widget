# IKEA table widget for macOS

Controls a desk with a Linak DPG1C Bluetooth control panel (IKEA IDÅSEN and similar).

- **IKEA table widget.app**: a background app with no Dock icon. Holds the Bluetooth connection and starts at login.
- **IKEA table widget** (the widget): height, status, ▲/▼ (5 cm step), and saved-position buttons
  (Standing on top, Sitting below). Positions and options are changed via "Edit Widget" (right-click the widget).
- **Keep Mac awake at the office**: while the app is connected to your desk, the Mac does not idle-sleep
  (the display can still turn off and lock). When the connection is lost (you left the office), normal sleep returns.
  Turn it off with "Keep Mac awake while connected to the desk" in "Edit Widget".
  Check it with `pmset -g assertions | grep -i desk`.

## Build
1. Install Xcode from the App Store and `brew install xcodegen`.
2. In this folder: `xcodegen`, then open `DeskWidget.xcodeproj`.
3. In both targets: Signing & Capabilities → Team = your Apple ID.
4. Run the DeskAgent scheme (⌘R). Allow Bluetooth.
5. First pairing: hold the Bluetooth button on the desk panel for ~3 s and confirm on the Mac.
   The phone app must be disconnected from the desk while you do this.
6. Right-click the desktop → "Edit Widgets" → "IKEA table widget".
7. In "Edit Widget", enter your desk name as the IKEA app shows it (e.g. "Desk 1234").

## Diagnostics
`Tools/blescan.swift` lists the Linak desks visible over Bluetooth:
`swiftc -O Tools/blescan.swift -o Tools/blescan && Tools/blescan 15`

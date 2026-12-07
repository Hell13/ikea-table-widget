// SleepGuard.swift
// Keeps the Mac from idle-sleeping while the agent holds a power assertion.
// The display may still turn off and the screen may still lock; closing the lid
// on battery still puts the Mac to sleep. Check with: pmset -g assertions

import Foundation
import IOKit.pwr_mgt
import os

private let log = Logger(subsystem: "com.deskwidget", category: "sleep")

@MainActor
final class SleepGuard {
    private var assertionID: IOPMAssertionID = 0
    private var active: Bool { assertionID != 0 }

    func preventSleep(reason: String) {
        guard !active else { return }
        var id: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &id)
        if result == kIOReturnSuccess {
            assertionID = id
            log.info("sleep prevented: \(reason, privacy: .public)")
        } else {
            log.error("IOPMAssertionCreateWithName failed: \(result, privacy: .public)")
        }
    }

    func allowSleep() {
        guard active else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        log.info("sleep allowed")
    }
}

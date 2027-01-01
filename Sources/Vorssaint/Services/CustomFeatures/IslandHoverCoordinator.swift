// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Runs an island button or an explore tile when the pointer rests on it,
/// added by this fork.
///
/// A click already does all of this. The point of hovering is that opening a
/// page is no longer an action of its own: resting on the Volume mixer button
/// shows the mixer, and the click is left for moving the slider.
///
/// Only one dwell is pending at a time, so crossing three buttons on the way
/// to the fourth runs the fourth and nothing else. Leaving before the delay is
/// up cancels it.
///
/// Nothing happens at all while `DefaultsKey.customIslandHoverDelay` is 0,
/// which is how the feature is switched off.
///
/// Everything here runs on the main thread: SwiftUI reports hover there and
/// the timer is scheduled on the main queue.
final class IslandHoverCoordinator {
    static let shared = IslandHoverCoordinator()

    private var work: DispatchWorkItem?
    /// What hover last ran, and when. Opening a page resizes the island, which
    /// moves the buttons, and a button that slides back under a pointer that
    /// never moved reports a fresh entry. Explore turns into Back once its
    /// grid is open, so that entry would close what the first one opened, and
    /// the two would take turns. Ignoring the same button for a moment after
    /// it acted leaves a deliberate return working and stops that.
    private var lastAction: (id: String, at: Date)?
    private static let repeatGuard: TimeInterval = 0.35

    private init() {}

    /// Whether resting on a button is allowed to run it.
    ///
    /// Only the actions that open or switch something. A button that does a
    /// job rather than showing one must stay click only: passing the pointer
    /// over the island must not mute the microphone, take a screenshot or
    /// start a screen recording. Settings opens a window of its own and the
    /// command bar takes the keyboard, so both wait for a click too.
    static func actsOnHover(_ action: NotchQuickAction) -> Bool {
        switch action {
        case .explore: return true
        case .settings, .pin: return false
        case .module: return true
        // A tool answers for itself: only the ones that open a page inside
        // the island. See `IslandTool.actsOnHover`.
        case .tool(let item): return item.actsOnHover
        case .control(let item):
            switch item {
            case .keepAwake, .microphone, .screenshot, .recording, .commandBar: return false
            case .volume, .brightness, .keyboardLight, .music, .mixer, .timer, .calendar,
                 .speedTest, .panel, .scratchpad: return true
            }
        }
    }

    /// One of the floating buttons around the island, entered or left.
    ///
    /// Explore acts on hover in both of its states: it opens the grid, and
    /// once the grid is open the same button has become Back, which closes it.
    func buttonHover(_ action: NotchQuickAction, service: NotchService, isInside: Bool) {
        guard Self.actsOnHover(action) else { return }
        dwell(action.id, isInside: isInside) {
            service.activateHoverAction { service.activateQuickAction(action) }
        }
    }

    /// A tile in the explore grid, entered or left.
    func sectionHover(_ module: NotchModule, service: NotchService, isInside: Bool) {
        // The same id a floating button for this module would use, so the
        // button sliding under the pointer as the page opens is caught by the
        // repeat guard too.
        dwell(NotchQuickAction.module(module).id, isInside: isInside) {
            service.activateHoverAction { service.select(module) }
        }
    }

    private func dwell(_ id: String, isInside: Bool, _ body: @escaping () -> Void) {
        work?.cancel()
        work = nil
        let delay = CustomFeaturesSupport.islandHoverDelay()
        guard isInside, delay > CustomFeaturesSupport.disabled else { return }
        if let last = lastAction, last.id == id, Date().timeIntervalSince(last.at) < Self.repeatGuard { return }
        let item = DispatchWorkItem { [weak self] in
            self?.lastAction = (id, Date())
            body()
        }
        work = item
        DispatchQueue.main.asyncAfter(deadline: .now() + CustomFeaturesSupport.seconds(delay),
                                      execute: item)
    }
}

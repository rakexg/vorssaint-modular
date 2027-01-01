// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// A utility from the Tools page that the island can carry as a button, added
/// by this fork.
///
/// The identity, the feature behind it and whether it is available live here,
/// in Core, because `NotchQuickAction` needs them and the test build compiles
/// that file. The name, the symbol and what the button actually does live in
/// `IslandToolActions`, which the test build leaves out.
///
/// These are not `NotchControlItem` cases, so nothing appears in the Controls
/// and shortcuts list and no saved preference changes: a tool reaches the
/// island only once the user adds a button for it in the Layout tab.
///
/// Offering another one is a case here and a row in `IslandToolActions`.
/// Keep awake, Mic mute, Screenshot, Recording and Scratchpad are left out on
/// purpose: they are already `NotchControlItem` cases, so offering them would
/// list them twice in the same popup.
enum IslandTool: String, CaseIterable {
    case media, urlCleaner, colorPicker, clipboard, cleaning, cameraPreview

    private var feature: AppFeature {
        switch self {
        case .media: return .mediaTools
        case .urlCleaner: return .urlCleaner
        case .colorPicker: return .colorPicker
        case .clipboard: return .clipboardHistory
        case .cleaning: return .cleaningMode
        case .cameraPreview: return .cameraPreview
        }
    }

    /// Whether the tool opens inside the island's own Tools page. The rest
    /// open something of their own.
    private var isHosted: Bool {
        switch self {
        case .media, .urlCleaner: return true
        case .colorPicker, .clipboard, .cleaning, .cameraPreview: return false
        }
    }

    /// Whether resting the pointer on the button may run it.
    ///
    /// Only the tools that open a page inside the island. Cleaning mode locks
    /// the keyboard, the colour picker takes over the pointer, the clipboard
    /// opens a window of its own and the camera turns a camera on, so all
    /// four wait for a click, for the same reason mute and screenshot do.
    var actsOnHover: Bool { isHosted }

    /// A hosted tool greys out while the Tools section is off, the way the
    /// mixer and the speed test already gate themselves on their own page.
    func isAvailable(in defaults: UserDefaults = .standard) -> Bool {
        guard feature.isAvailable(in: defaults) else { return false }
        guard isHosted else { return true }
        return NotchSupport.modules(in: defaults).contains(.tools)
    }
}

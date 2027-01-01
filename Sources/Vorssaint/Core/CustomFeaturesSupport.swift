// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// Preferences this fork adds on top of upstream, kept together so they are
/// easy to find and easy to carry across an upstream merge.
///
/// Every delay is stored in milliseconds as a `Double`, because the settings
/// page edits it as a plain number. Zero is not a short delay: it means the
/// behaviour is switched off, which is why `sanitized` lets it through
/// untouched while clamping every other value into `delayRange`.
enum CustomFeaturesSupport {
    /// Rest this long on the menu bar icon before the panel opens.
    static let defaultPanelOpenDelay: Double = 250
    /// Rest this long on a section icon before that section is shown.
    static let defaultSectionDelay: Double = 120
    /// Rest this long on a utility row before its tool opens beside the panel.
    /// Same number as the section row to start with, its own key so it can be
    /// switched off on its own.
    static let defaultRowDelay: Double = 120
    /// Wait this long after the pointer leaves before a hover opened panel closes.
    static let defaultPanelCloseDelay: Double = 500
    /// Rest this long on one of the island's floating buttons, or on a tile in
    /// its explore grid, before it does what a click on it does. Much longer
    /// than the panel's rows: the buttons ring the island and the tiles fill
    /// it, so the pointer crosses several of them on its way to the one it
    /// wants, and it also crosses them on its way out of the island.
    static let defaultIslandHoverDelay: Double = 500

    /// Off.
    static let disabled: Double = 0
    /// Anything below 50 ms is indistinguishable from no delay at all, and
    /// anything above 5000 ms (five seconds) is long enough to look broken.
    static let delayRange: ClosedRange<Double> = 50...5000

    /// 0 stays 0, a usable number is clamped into range, and anything that is
    /// not a number at all falls back to the default rather than switching the
    /// behaviour off by accident.
    static func sanitized(_ value: Double, default fallback: Double) -> Double {
        guard value.isFinite else { return fallback }
        let rounded = value.rounded()
        if rounded <= disabled { return disabled }
        return min(delayRange.upperBound, max(delayRange.lowerBound, rounded))
    }

    /// Timers and AppKit work in seconds; the stored value is milliseconds.
    static func seconds(_ milliseconds: Double) -> TimeInterval { milliseconds / 1000 }

    /// The stored value for `key`, sanitized, reading the registered default
    /// when the key has never been written.
    static func delay(_ key: String, default fallback: Double,
                      in defaults: UserDefaults = .standard) -> Double {
        sanitized(defaults.object(forKey: key) as? Double ?? fallback, default: fallback)
    }

    static func panelOpenDelay(in defaults: UserDefaults = .standard) -> Double {
        delay(DefaultsKey.customPanelOpenDelay, default: defaultPanelOpenDelay, in: defaults)
    }

    static func sectionDelay(in defaults: UserDefaults = .standard) -> Double {
        delay(DefaultsKey.customSectionHoverDelay, default: defaultSectionDelay, in: defaults)
    }

    static func rowHoverDelay(in defaults: UserDefaults = .standard) -> Double {
        delay(DefaultsKey.customRowHoverDelay, default: defaultRowDelay, in: defaults)
    }

    static func panelCloseDelay(in defaults: UserDefaults = .standard) -> Double {
        delay(DefaultsKey.customPanelCloseDelay, default: defaultPanelCloseDelay, in: defaults)
    }

    static func islandHoverDelay(in defaults: UserDefaults = .standard) -> Double {
        delay(DefaultsKey.customIslandHoverDelay, default: defaultIslandHoverDelay, in: defaults)
    }
}

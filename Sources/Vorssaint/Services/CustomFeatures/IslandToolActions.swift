// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What an island tool button is called, looks like and does, added by this
/// fork. `IslandTool` in Core holds its identity and availability.
///
/// A tile in the Tools page already carries its own name, symbol and
/// behaviour, so a button for one needs no new preference and no new string.
///
/// `QuickLauncherService.run` is not reused for the tools that open something
/// of their own. It calls `hide()`, which is written for the floating
/// launcher panel and collapses the island only when the Tools page happens
/// to be the open one. The island closes through `NotchService.perform`,
/// which is what its own action tiles already use.
enum IslandToolActions {
    /// The tile in the Tools page this button stands for.
    private static func launcherItem(_ tool: IslandTool) -> QuickLauncherItem {
        switch tool {
        case .media: return .media
        case .urlCleaner: return .urlCleaner
        case .colorPicker: return .colorPicker
        case .clipboard: return .clipboard
        case .cleaning: return .cleaning
        case .cameraPreview: return .cameraPreview
        }
    }

    /// The same symbol the tool's own tile uses, which is not always the
    /// symbol of the feature behind it.
    static func symbol(_ tool: IslandTool) -> String {
        switch tool {
        case .media: return "photo.on.rectangle.angled"
        case .urlCleaner: return "link"
        case .colorPicker: return "eyedropper"
        case .clipboard: return "doc.on.clipboard"
        case .cleaning: return "keyboard"
        case .cameraPreview: return "web.camera"
        }
    }

    static func title(_ tool: IslandTool, _ l10n: L10n) -> String {
        switch tool {
        case .media: return l10n.s.mediaName
        case .urlCleaner: return l10n.s.urlCleanerName
        case .colorPicker: return l10n.s.colorPickerName
        case .clipboard: return FeatureStrings.clipboard(l10n.language).title
        case .cleaning: return l10n.s.cleaningMenuItem
        case .cameraPreview: return FeatureStrings.cameraPreview(l10n.language).pageTitle
        }
    }

    static func run(_ tool: IslandTool, service: NotchService) {
        guard tool.isAvailable() else { return }
        switch tool {
        case .media, .urlCleaner:
            // The island's Tools page and the floating launcher share one
            // service, so the utility opened here is the one the island draws.
            service.select(.tools)
            QuickLauncherService.shared.run(launcherItem(tool))
        case .colorPicker:
            service.perform { ColorSamplerService.shared.pick() }
        case .clipboard:
            service.perform { ClipboardHistoryService.shared.showHistoryWindow() }
        case .cleaning:
            service.perform { CleaningModeManager.shared.activate() }
        case .cameraPreview:
            // Unlike the camera section's own button, this starts the capture
            // too, so the page arrives with the camera already running
            // instead of showing a Start button. `showInNotchIfEnabled`
            // opens the island itself, so it must not be wrapped in
            // `perform`, which would collapse it first.
            if !CameraPreviewService.shared.showInNotchIfEnabled() {
                service.perform { CameraPreviewService.shared.show() }
            }
        }
    }
}

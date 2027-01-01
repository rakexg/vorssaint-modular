// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// A utility that takes over the panel to show something, as opposed to one
/// that closes the panel and goes off to do a job.
///
/// Added by this fork. The split matters twice: only these rows carry the
/// disclosure arrow, and only these rows show their tool beside the panel on
/// hover. `UtilityPanelItem.hoverTool` below is the single place that decides
/// which group a row is in, and it is an exhaustive switch on purpose, so a
/// row added later does not compile until it has said which group it is in.
///
/// The raw value is here for the side panel probe, which takes one as its
/// argument. See the feature document for how to wire the probe back in.
enum PanelTool: String {
    case appUpdates, cleaner, homebrew, media, clipboard, windowLayout
    case uninstaller, cleanURL, portManager
}

/// Whether the row under this view shows its own disclosure arrow. Set once
/// where the rows are built, so `UtilityActionButton` does not need to know
/// which item it is drawing.
private struct UtilityRowDisclosureKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var utilityRowShowsDisclosure: Bool {
        get { self[UtilityRowDisclosureKey.self] }
        set { self[UtilityRowDisclosureKey.self] = newValue }
    }
}

/// The contents of the panel that appears beside the main one: the same tool
/// view the panel itself would host, with the panel's own backdrop around it.
struct PanelToolSideView: View {
    let tool: PanelTool
    /// Called with the height the window should take: the tool's own height
    /// while it is under the cap, the cap itself once it is over.
    var onHeightChange: (CGFloat) -> Void
    var onClose: () -> Void

    @AppStorage(DefaultsKey.liquidGlassEnabled) private var liquidGlassEnabled = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    /// Media keeps its workspace in a host object. The side panel owns its
    /// own, so it never fights the one the panel's own Media view uses.
    @State private var mediaHost = MediaWorkspaceHost()
    /// The height the tool actually took inside the scroll view, reported by
    /// SwiftUI itself. Zero until the first measurement lands; the window
    /// stays hidden until then rather than guessing.
    ///
    /// `NSHostingView.fittingSize` cannot be used for this. Measured on the
    /// Cleaner tool it said 462 while the tool laid itself out at about 480,
    /// and `intrinsicContentSize` said 421. A hosting view centres content
    /// that does not fit, so the difference was cut off the top and the
    /// bottom, which is what cropped the tool's title.
    @State private var contentHeight: CGFloat = 0

    private static let cornerRadius: CGFloat = 12

    var body: some View {
        ScrollView(.vertical) {
            content
                .padding(12)
                .background(
                    // Measured here, inside the scroll view, because this is
                    // the one place the tool is laid out at its own height.
                    // A preference cannot carry it out: preferences do not
                    // cross a `ScrollView`, which was measured and confirmed.
                    GeometryReader { proxy in
                        Color.clear.onChange(of: proxy.size.height, initial: true) { _, height in
                            guard abs(height - contentHeight) > 0.5 else { return }
                            contentHeight = height
                        }
                    }
                )
        }
            .scrollBounceBehavior(.basedOnSize)
            .frame(width: PanelToolSideWindow.width, height: windowHeight)
            .background {
                if HUDBackdrop.drawsLiquidGlass(enabled: liquidGlassEnabled,
                                                reduceTransparency: reduceTransparency) {
                    HUDBackdrop(cornerRadius: Self.cornerRadius)
                } else {
                    RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                        .fill(.regularMaterial)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .onHover { PanelHoverCoordinator.shared.sideWindowHover($0) }
            .onChange(of: windowHeight, initial: true) { _, height in onHeightChange(height) }
    }

    /// The tool's own height until it reaches the cap, then the cap, with the
    /// rest scrolling. The scroll view is always there, so content that
    /// arrives after the window opens scrolls instead of being cut off.
    ///
    /// Before the first measurement this is the cap, not zero: a scroll view
    /// laid out at zero height leaves its clip view scrolled away from the
    /// top, and the tool's own title is then out of sight. The window is
    /// transparent until the first height arrives, so the cap is never seen.
    private var windowHeight: CGFloat {
        contentHeight > 0 ? min(contentHeight, PanelToolSideWindow.maximumHeight)
                          : PanelToolSideWindow.maximumHeight
    }

    @ViewBuilder
    private var content: some View {
        switch tool {
        case .appUpdates: PanelAppUpdatesView(onClose: onClose)
        case .cleaner: PanelCleanerView(onClose: onClose)
        case .homebrew: PanelHomebrewView(onClose: onClose)
        case .media: PanelMediaView(host: mediaHost, onClose: onClose)
        case .clipboard: PanelClipboardView(onClose: onClose)
        case .windowLayout: PanelWindowLayoutView(onClose: onClose)
        case .uninstaller: PanelUninstallerView(onClose: onClose)
        case .cleanURL: PanelURLCleanerView(onClose: onClose)
        case .portManager: PanelPortManagerView(onClose: onClose)
        }
    }
}

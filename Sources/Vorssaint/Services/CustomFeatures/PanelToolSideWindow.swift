// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// The panel that appears beside the menu panel, showing the tool under the
/// pointer without taking the main panel's place.
///
/// Added by this fork. It is a non-activating panel, like the Shelf, so the
/// menu panel keeps its own focus and the tool inside stays usable.
final class PanelToolSideWindow {
    static let shared = PanelToolSideWindow()
    /// The menu panel's own width, so the two read as a pair.
    static let width: CGFloat = 308
    /// Every side panel stops growing here. A shorter tool takes its own
    /// height; a taller one scrolls inside this.
    static let maximumHeight: CGFloat = 480

    private var panel: OverlayPanel?
    private(set) var tool: PanelTool?
    /// Where the window was asked to sit, kept so a later height change can
    /// place it again rather than only growing downward from where it was.
    private var anchorFrame: NSRect = .zero
    private var rowTop: CGFloat = 0
    private var visibleFrame: NSRect = .zero

    private init() {}

    var isVisible: Bool { panel?.isVisible == true }

    /// Shows `tool` beside `anchorFrame`, with its top near `rowTop`.
    /// Called again with another tool while open, it swaps the content and
    /// leaves the window where it is, so it reads as one panel following the
    /// pointer rather than two panels opening and closing.
    func show(_ tool: PanelTool, besides anchorFrame: NSRect, rowTop: CGFloat, on screen: NSScreen?) {
        self.anchorFrame = anchorFrame
        self.rowTop = rowTop
        self.tool = tool
        visibleFrame = (screen ?? NSScreen.main)?.visibleFrame ?? .zero

        let host = NSHostingView(rootView: PanelToolSideView(
            tool: tool,
            onHeightChange: { [weak self] height in self?.apply(height: height) },
            onClose: { [weak self] in self?.hide() }))
        host.frame.size = NSSize(width: Self.width, height: Self.maximumHeight)

        let window = panel ?? makePanel()
        panel = window
        window.contentView = host

        // The height comes from the tool itself, through `apply(height:)`, so
        // the window is ordered in transparent and only then sized and shown.
        // A window that is not on screen is never laid out, and a view that is
        // never laid out never reports a height.
        if !window.isVisible {
            window.alphaValue = 0
            window.setFrame(placement(for: NSSize(width: Self.width, height: Self.maximumHeight)),
                            display: false)
            window.orderFrontRegardless()
        }
        PanelInteractionState.shared.sideToolIsShowing = true
    }

    /// Follows the height the tool reports, capped, with the top of the window
    /// kept at the hovered row.
    private func apply(height: CGFloat) {
        guard let panel, height > 1 else { return }
        let size = NSSize(width: Self.width, height: min(height, Self.maximumHeight))
        if abs(size.height - panel.frame.height) > 0.5 || panel.alphaValue == 0 {
            panel.setFrame(placement(for: size), display: true)
        }
        if panel.alphaValue == 0 { panel.alphaValue = 1 }
    }

    private func placement(for size: NSSize) -> NSRect {
        PanelToolSideWindowPlacement.frame(size: size,
                                           besides: anchorFrame,
                                           rowTop: rowTop,
                                           within: visibleFrame)
    }

    func hide() {
        guard panel?.isVisible == true else {
            PanelInteractionState.shared.sideToolIsShowing = false
            return
        }
        panel?.orderOut(nil)
        panel?.contentView = nil
        tool = nil
        PanelInteractionState.shared.sideToolIsShowing = false
    }

    /// True while the pointer is over the side panel, read at the moment a
    /// close is about to run rather than trusting the last hover report: a
    /// window that has just moved can miss the exit of the place it left.
    func containsPointer() -> Bool {
        guard let panel, panel.isVisible else { return false }
        return panel.frame.contains(NSEvent.mouseLocation)
    }

    private func makePanel() -> OverlayPanel {
        let panel = OverlayPanel(contentRect: .zero,
                                 styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.animationBehavior = .utilityWindow
        return panel
    }
}

/// Where the side panel goes. Pure maths, kept out of the window so it can be
/// reasoned about and tested on its own.
enum PanelToolSideWindowPlacement {
    static let gap: CGFloat = 8

    /// To the right of the panel, or to the left when the right has no room,
    /// with the top of the window near the hovered row and the whole of it
    /// kept on screen.
    static func frame(size: NSSize, besides anchor: NSRect, rowTop: CGFloat,
                      within visible: NSRect) -> NSRect {
        var x = anchor.maxX + gap
        if x + size.width > visible.maxX {
            x = anchor.minX - gap - size.width
        }
        x = min(max(x, visible.minX), max(visible.minX, visible.maxX - size.width))

        let top = min(rowTop, visible.maxY)
        var y = top - size.height
        y = max(y, visible.minY)
        if y + size.height > visible.maxY { y = visible.maxY - size.height }
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
}

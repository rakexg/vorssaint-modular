// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Reports the pointer entering and leaving the menu bar button.
///
/// `NSStatusBarButton` sends only mouse up through its action, so hovering
/// needs a tracking area, and a tracking area needs a view to own it. This
/// view sits in the button's bounds and answers nil to every hit test, so
/// clicks, drags and the right click menu still reach the button itself.
final class StatusItemHoverTracker: NSView {
    var onEnter: (() -> Void)?
    var onExit: (() -> Void)?

    /// Follows the button as the menu bar item grows and shrinks with its
    /// readings, so the tracked area never lags behind what is drawn.
    func install(in button: NSStatusBarButton) {
        guard superview !== button else { return }
        removeFromSuperview()
        frame = button.bounds
        autoresizingMask = [.width, .height]
        button.addSubview(self)
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for area in trackingAreas { removeTrackingArea(area) }
        // .activeAlways: the menu bar is reachable while another app is front.
        addTrackingArea(NSTrackingArea(rect: .zero,
                                       options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self))
    }

    override func mouseEntered(with event: NSEvent) { onEnter?() }

    override func mouseExited(with event: NSEvent) { onExit?() }
}

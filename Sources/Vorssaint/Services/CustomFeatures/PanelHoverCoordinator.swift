// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit

/// Opens the menu panel when the pointer rests on the menu bar icon, and
/// closes it again once the pointer has left both the icon and the panel.
///
/// The timing lives here rather than in the app delegate or a view: it is the
/// whole of the behaviour, and it is the part worth reading in one piece. The
/// app delegate supplies the three closures, because opening and closing the
/// panel stays its job.
///
/// Nothing happens at all while `DefaultsKey.customPanelOpenDelay` is 0, which
/// is how the feature is switched off.
///
/// Everything here runs on the main thread: the tracking area and the panel's
/// own hover both report there, and the timers are scheduled on the main queue.
final class PanelHoverCoordinator {
    static let shared = PanelHoverCoordinator()

    /// Opens the panel exactly as a click on the icon does.
    var openPanel: (() -> Void)?
    /// Closes the panel this coordinator opened.
    var closePanel: (() -> Void)?
    /// Whether the panel is on screen right now.
    var panelIsOpen: (() -> Bool)?
    /// The menu panel's window frame on screen, so the side panel can sit
    /// beside it. Nil while the panel is not on screen.
    var panelFrame: (() -> NSRect?)?

    private var openWork: DispatchWorkItem?
    private var closeWork: DispatchWorkItem?
    private var rowWork: DispatchWorkItem?
    private var sideCloseWork: DispatchWorkItem?
    private var pointerOnRow = false
    private var pointerInSideWindow = false
    private var pointerOnIcon = false
    private var pointerInPanel = false
    /// Only a panel this coordinator opened closes itself. One opened by a
    /// click behaves as it always has and waits to be dismissed.
    private var openedByHover = false

    private init() {}

    func iconEntered() {
        pointerOnIcon = true
        cancelClose()
        let delay = CustomFeaturesSupport.panelOpenDelay()
        guard delay > CustomFeaturesSupport.disabled else { return }
        guard panelIsOpen?() != true else { return }
        schedule(&openWork, after: delay) { [weak self] in
            guard let self, self.pointerOnIcon, self.panelIsOpen?() != true else { return }
            self.openedByHover = true
            self.openPanel?()
        }
    }

    func iconExited() {
        pointerOnIcon = false
        openWork?.cancel()
        openWork = nil
        scheduleCloseIfNeeded()
    }

    /// The panel's own pointer tracking, so crossing the gap between the icon
    /// and the panel does not count as leaving.
    func panelHover(_ inside: Bool) {
        pointerInPanel = inside
        if inside { cancelClose() } else { scheduleCloseIfNeeded() }
    }

    /// A utility row that hosts a tool, hovered or left. Rows that close the
    /// panel and act have no tool and never reach here.
    func rowHover(_ tool: PanelTool, isInside: Bool) {
        rowWork?.cancel()
        rowWork = nil
        pointerOnRow = isInside
        guard isInside else {
            scheduleSideCloseIfNeeded()
            return
        }
        cancelSideClose()
        let delay = CustomFeaturesSupport.rowHoverDelay()
        guard delay > CustomFeaturesSupport.disabled else { return }
        // Already showing this one: nothing to do but keep it.
        guard PanelToolSideWindow.shared.tool != tool else { return }
        schedule(&rowWork, after: delay) { [weak self] in
            guard let self, self.pointerOnRow, let frame = self.panelFrame?() else { return }
            PanelToolSideWindow.shared.show(tool, besides: frame,
                                            rowTop: NSEvent.mouseLocation.y + Self.rowTopInset,
                                            on: NSScreen.screens.first { $0.frame.contains(frame.origin) })
        }
    }

    /// The side panel's own pointer tracking, so moving from the row into the
    /// tool does not close it, and the main panel does not close either.
    func sideWindowHover(_ inside: Bool) {
        pointerInSideWindow = inside
        if inside {
            cancelSideClose()
            cancelClose()
        } else {
            scheduleSideCloseIfNeeded()
            scheduleCloseIfNeeded()
        }
    }

    /// Takes the side panel away with whatever closed the main one.
    private func hideSideTool() {
        rowWork?.cancel()
        rowWork = nil
        cancelSideClose()
        pointerOnRow = false
        pointerInSideWindow = false
        PanelToolSideWindow.shared.hide()
    }

    /// The pointer sits on the row; the window's top goes a little above it so
    /// the tool lines up with the row rather than hanging below the cursor.
    private static let rowTopInset: CGFloat = 24

    private func scheduleSideCloseIfNeeded() {
        guard PanelToolSideWindow.shared.isVisible else { return }
        guard !pointerOnRow, !pointerInSideWindow else { return }
        let delay = CustomFeaturesSupport.panelCloseDelay()
        let wait = delay > CustomFeaturesSupport.disabled ? delay : CustomFeaturesSupport.defaultPanelCloseDelay
        schedule(&sideCloseWork, after: wait) {
            guard !PanelToolSideWindow.shared.containsPointer() else { return }
            PanelToolSideWindow.shared.hide()
        }
    }

    private func cancelSideClose() {
        sideCloseWork?.cancel()
        sideCloseWork = nil
    }

    /// A click owns the panel from then on, whoever opened it.
    func panelTakenOverByClick() {
        openedByHover = false
        cancelClose()
        openWork?.cancel()
        openWork = nil
    }

    /// The panel has gone, by any route.
    func panelClosed() {
        openedByHover = false
        pointerInPanel = false
        cancelClose()
        hideSideTool()
    }

    private func scheduleCloseIfNeeded() {
        guard openedByHover, !pointerOnIcon, !pointerInPanel, !pointerInSideWindow else { return }
        // A panel showing a tool must not close itself. Opening a tool can
        // make the panel shorter, which leaves the pointer outside it through
        // no move of the user's, and closing then would take the tool with it.
        guard PanelInteractionState.shared.hostedSettingsPage == nil else { return }
        let delay = CustomFeaturesSupport.panelCloseDelay()
        // 0 means it stays open until something else dismisses it.
        guard delay > CustomFeaturesSupport.disabled else { return }
        schedule(&closeWork, after: delay) { [weak self] in
            guard let self, self.openedByHover, !self.pointerOnIcon, !self.pointerInPanel,
                  !self.pointerInSideWindow, !PanelToolSideWindow.shared.containsPointer() else { return }
            self.openedByHover = false
            self.closePanel?()
        }
    }

    private func cancelClose() {
        closeWork?.cancel()
        closeWork = nil
    }

    private func schedule(_ slot: inout DispatchWorkItem?, after milliseconds: Double,
                          _ body: @escaping () -> Void) {
        slot?.cancel()
        let work = DispatchWorkItem(block: body)
        slot = work
        DispatchQueue.main.asyncAfter(deadline: .now() + CustomFeaturesSupport.seconds(milliseconds),
                                      execute: work)
    }
}

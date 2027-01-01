// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import SwiftUI

/// Settings for the behaviours this fork adds on top of upstream.
///
/// Its labels are English in every language on purpose. Upstream's `Strings`
/// is one struct that all 18 languages fill in, so a label added there would
/// mean 18 translations and a constant source of merge conflicts. Keeping
/// these few strings here costs nothing and keeps the fork's own settings in
/// one file.
struct CustomFeaturesSettings: View {
    /// Which row of the Custom Features section was picked. One feature today;
    /// the next one adds its own anchor and its own branch in `body`.
    let anchor: SettingsSectionAnchor?

    init(anchor: SettingsSectionAnchor? = nil) { self.anchor = anchor }

    private enum Text {
        static let section = "Menu panel hover"
        static let openTitle = "Open the panel when the pointer rests on the menu bar icon"
        static let openCaption =
            "How long the pointer has to stay on the icon before the panel opens, so passing over it does nothing. 0 switches this off and the icon opens the panel on a click, as it always has."
        static let sectionTitle = "Switch section when the pointer rests on a section icon"
        static let sectionCaption =
            "The same wait for the icons along the top of the panel. It stops every section in between flashing past while the pointer travels to the one you want. 0 switches this off."
        static let rowTitle = "Show a tool beside the panel when the pointer rests on its row"
        static let rowCaption =
            "Rows that open something in the panel, such as Cleaner or Homebrew, show it in a second panel beside the first instead, so the main panel stays where it is. Rows that just do a job, such as Screenshot, are not affected. 0 switches this off."
        static let closeTitle = "Close a hover opened panel after the pointer leaves"
        static let closeCaption =
            "The grace period for crossing the gap between the icon and the panel. Only panels opened by hover close themselves; one you opened with a click stays until you dismiss it. 0 means it never closes on its own."
        static let range = "0, or 50 to 5000 milliseconds. 1000 ms is one second."
        static let restore = "Restore defaults"
        static let restoreCaption =
            "Back to 250 ms for the icon, 120 ms for the section row, 120 ms for the utility rows and 500 ms for closing."

        static let islandSection = "Dynamic island hover"
        static let islandTitle = "Act on a button or a section the pointer rests on"
        static let islandCaption =
            "Covers the floating buttons around the open island and the tiles in its explore grid. Only the ones that open or switch something: resting on Volume mixer shows the mixer, so the click is left for the slider. Pin, Keep awake, Microphone, Screenshot, Screen recording, Settings and the command bar still need a click, because hovering past them should not mute a microphone or start a recording. 0 switches this off and everything opens on a click, as upstream has it."
        static let islandRestore = "Restore default"
        static let islandRestoreCaption = "Back to 500 ms."
    }

    @AppStorage(DefaultsKey.customPanelOpenDelay) private var openDelay = CustomFeaturesSupport.defaultPanelOpenDelay
    @AppStorage(DefaultsKey.customSectionHoverDelay) private var sectionDelay = CustomFeaturesSupport.defaultSectionDelay
    @AppStorage(DefaultsKey.customRowHoverDelay) private var rowDelay = CustomFeaturesSupport.defaultRowDelay
    @AppStorage(DefaultsKey.customPanelCloseDelay) private var closeDelay = CustomFeaturesSupport.defaultPanelCloseDelay
    @AppStorage(DefaultsKey.customIslandHoverDelay) private var islandDelay = CustomFeaturesSupport.defaultIslandHoverDelay

    var body: some View {
        Form {
            Section(Text.section) {
                delayRow(Text.openTitle, caption: Text.openCaption,
                         value: $openDelay, default: CustomFeaturesSupport.defaultPanelOpenDelay)
                delayRow(Text.sectionTitle, caption: Text.sectionCaption,
                         value: $sectionDelay, default: CustomFeaturesSupport.defaultSectionDelay)
                delayRow(Text.rowTitle, caption: Text.rowCaption,
                         value: $rowDelay, default: CustomFeaturesSupport.defaultRowDelay)
                delayRow(Text.closeTitle, caption: Text.closeCaption,
                         value: $closeDelay, default: CustomFeaturesSupport.defaultPanelCloseDelay)
                SwiftUI.Text(Text.range).font(.caption).foregroundStyle(.secondary)
                Button(Text.restore) {
                    openDelay = CustomFeaturesSupport.defaultPanelOpenDelay
                    sectionDelay = CustomFeaturesSupport.defaultSectionDelay
                    rowDelay = CustomFeaturesSupport.defaultRowDelay
                    closeDelay = CustomFeaturesSupport.defaultPanelCloseDelay
                }
                SwiftUI.Text(Text.restoreCaption).font(.caption).foregroundStyle(.secondary)
            }
            Section(Text.islandSection) {
                delayRow(Text.islandTitle, caption: Text.islandCaption,
                         value: $islandDelay, default: CustomFeaturesSupport.defaultIslandHoverDelay)
                SwiftUI.Text(Text.range).font(.caption).foregroundStyle(.secondary)
                Button(Text.islandRestore) { islandDelay = CustomFeaturesSupport.defaultIslandHoverDelay }
                SwiftUI.Text(Text.islandRestoreCaption).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    /// A plain number of milliseconds, clamped on its way into preferences so
    /// a typed 25000 cannot leave the behaviour looking broken.
    private func delayRow(_ title: String, caption: String,
                          value stored: Binding<Double>, default fallback: Double) -> some View {
        let value = Binding<Int>(
            get: { Int(CustomFeaturesSupport.sanitized(stored.wrappedValue, default: fallback)) },
            set: { stored.wrappedValue = CustomFeaturesSupport.sanitized(Double($0), default: fallback) })
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                SwiftUI.Text(title)
                Spacer(minLength: 12)
                TextField(title, value: value, format: .number)
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 70)
                SwiftUI.Text("ms").foregroundStyle(.secondary)
            }
            SwiftUI.Text(caption).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

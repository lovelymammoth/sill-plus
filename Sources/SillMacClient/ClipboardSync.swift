import Foundation
import StreamProtocol

/// The clipboard, Sill Viewer's side (kind 32, both ways; sill-plus). The wire and the host are
/// upstream's (Clipboard.swift, ClipboardPolicy, HostClipboard; docs/clipboard-plan.md): the Viewer is
/// one more device that subscribes, as the iPhone and iPad app does, with ClipboardPolicy's rules for
/// the subscription and for which text from the Mac it writes. What differs is how this Mac's own
/// copies go the other way:
///
/// - The Mac → this Mac: every copy the Mac sends (only while its Share clipboard with devices is on
///   and macOS there lets Sill read the clipboard) becomes this Mac's clipboard at once, written for
///   this Mac only (`.currentHostOnly`: Universal Clipboard does not carry it on), so ⌘C on the
///   picture and ⌘V in a local app just works.
/// - This Mac → the Mac: no chip and no Paste button. A ⌘V typed into the picture (`isPaste`) first
///   sends this Mac's clipboard text, when it changed since the Viewer last dealt with it
///   (`beforePaste`), then the ⌘V itself. Both go in order on the session's one connection, and the
///   host writes a device's text before it reads the next message (HostClipboard's `Board.write` is
///   synchronous on its main actor), so the Mac's ⌘V pastes what was copied here. The read happens
///   only at a ⌘V the person typed: nothing here reads this Mac's clipboard on its own (macOS 15.4's
///   paste privacy), and nothing copied here leaves this Mac until it is pasted there.
///
/// Pure (Foundation and StreamProtocol); `Tests/checks/mac-client-keys` checks it.
enum ClipboardSync {
    /// V's virtual key on a Mac keyboard (ANSI and every layout's key position).
    static let vKey: UInt16 = 9

    /// A ⌘V typed into the picture: V with ⌘, without ⌃ or ⌥ (⌃⌥⌘ chords stay this app's; ⌥⌘V is
    /// Finder's move, which pastes nothing). ⇧ may come with it: ⇧⌥⌘V is excluded by ⌥, ⇧⌘V is "Paste
    /// and Match Style" in many apps, which pastes the same clipboard. `modifiers`: the event's
    /// device-independent flags (KeyModifiers' bits).
    static func isPaste(keyCode: UInt16, modifiers: UInt64) -> Bool {
        let m = KeyModifiers(rawValue: modifiers)
        return keyCode == vKey && m.contains(.command) && !m.contains(.control) && !m.contains(.option)
    }

    enum BeforePaste: Equatable {
        /// Send this kind 32 before the ⌘V; this Mac's clipboard at `changeCount` is then dealt with.
        case send(Data, changeCount: Int)
        /// Longer than `Clipboard.maxTextBytes`: nothing sent (the Mac pastes its own clipboard), and
        /// this change counted as dealt with, so it is not read again at every ⌘V.
        case tooLong(changeCount: Int)
        /// Nothing to send: the switch off, a Mac that does not take the clipboard, no change since
        /// the Viewer last dealt with this Mac's clipboard, or no text on it.
        case nothing
    }

    /// What a ⌘V sends first. `changeCount`: this Mac's clipboard's now; `handled`: the one the Viewer
    /// last dealt with (sent it, wrote the Mac's text, or found it too long), nil before any.
    /// `text` is read only when everything else says to send.
    static func beforePaste(switchOn: Bool, hostClipboard: Int?, changeCount: Int, handled: Int?,
                            text: () -> String?) -> BeforePaste {
        guard switchOn, ClipboardPolicy.hostTakes(hostClipboard), changeCount != handled else { return .nothing }
        guard let text = text(), !text.isEmpty else { return .nothing }
        guard let data = ClipboardPolicy.payload(text: text) else { return .tooLong(changeCount: changeCount) }
        return .send(data, changeCount: changeCount)
    }

    // MARK: Words

    static let menuTitle = "Share Clipboard with the Mac"
    static let menuHelp = "Text copied on the Mac comes to this Mac's clipboard; text copied here goes to the Mac when you press ⌘V in the picture."
}

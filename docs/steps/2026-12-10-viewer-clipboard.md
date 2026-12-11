**Sill Viewer: the clipboard both ways (2026-12-10, branch `viewer-clipboard` from main at 13093c4;
sill-plus).** Michael: "transfer clipboard from sill to sill viewer and vice versa". The host side is
upstream's kind 32 as it is (Clipboard.swift, ClipboardPolicy, HostClipboard; docs/clipboard-plan.md,
docs/steps/2026-10-14-clipboard.md): nothing changes on the host.
- Viewer (`Sources/SillMacClient`): `StreamSession` subscribes with `{}` while the Mac's list says
  `clipboard` and Session › Share Clipboard with the Mac (`ClientPrefs.sharesClipboard`, on by default)
  is on, and sends `{"stop":true}` when it goes off (ClipboardPolicy.deviceSubscription). A kind 32
  from the Mac becomes this Mac's clipboard at once (`.currentHostOnly`; ClipboardPolicy.deviceWrites),
  with no 10-minute expiry and no chip: on a Mac the copy is wanted for ⌘V in a local app.
- This Mac → the Mac: at a ⌘V typed into the picture (`ClipboardSync.isPaste`: V with ⌘, without ⌃ or
  ⌥), this Mac's clipboard text goes first when its change count moved since the Viewer last dealt with
  it (`ClipboardSync.beforePaste`; the count kept for the launch, so a reconnect never sends an old
  copy over a newer one made on the Mac), then the ⌘V. One connection, in order, and HostClipboard's
  write of a device's text is synchronous on the host's main actor before the next message, so the
  Mac's ⌘V pastes it. This Mac's clipboard is read only at that ⌘V, never on its own (macOS 15.4's
  paste privacy), so nothing copied here leaves until it is pasted there.
- Checks: `Tests/checks/mac-client-keys` compiles ClipboardSync.swift (which key is a paste, what a ⌘V
  sends, that the clipboard is not read when nothing would go) with five mutants;
  `Scripts/mac-client-check.sh`'s new `clipboard` case runs `SillMacClient --headless --clipboard NAME`
  against a synthetic host with `SILL_TEST_PASTEBOARD`: a ⌘V's text lands on the host's pasteboard and
  a copy there comes to the client's own (`NSPasteboard.withUniqueName`), never this Mac's clipboard.
- Live, owed: whether macOS 27 counts the Viewer's read at a ⌘V that its key monitor or event tap
  takes as a person's paste (no alert) or asks once (Paste from Other Apps).
- Released as v0.6.2-plus.2 (2026-12-11; both apps 0.6.2-plus.2, signed ad hoc).

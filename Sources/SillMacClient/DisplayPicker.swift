import StreamProtocol

/// The bar's monitor buttons (pure; checked in Tests/checks/mac-client-keys): what a window list says of the
/// Mac's displays, read the same way from each kind of host.
///
/// - sill-plus 0.6.2-plus.1 and later: `displays` (the Desktop's stops with their IDs, kind 40) beside
///   upstream's `desktopDisplays`, `desktopDisplay` (the stop shown, counting from 1) and `desktopDisplayNames`.
///   A button per stop; a click sends kind 40 with its ID.
/// - sill-plus 0.5.1-plus.1 and .2: `displays`, and `desktopDisplay` the shown display's ID (the key upstream
///   0.6.2 later took for the stop's number), no `desktopDisplays`. A button per display, kind 40 as before.
/// - Upstream 0.6.2: `desktopDisplays` 2 or more with the stops' names, no `displays`: no kind 40 there. One
///   Desktop button, "Desktop 2", that steps to the next stop with kind 47 while the Desktop streams, as the
///   iPhone and iPad do.
/// - Anything else (one display, a locked Mac, an older host): the plain Desktop button.
/// - From upstream 0.7 (and this fork's 0.7.1-plus.1) the last stop can be the Virtual Desktop (`desktopVirtual`, its
///   number among the stops): listed before its display exists, with ID 0 and no size until a pick or a step makes it.
///   Its button says "Virtual Desktop" (the stepper "Virtual") with a dashed screen, as the iPhone and iPad show it.
enum DisplayPicker: Equatable {
    /// One button per display; `shown` is the one the Desktop shows (or comes back to), when known.
    case buttons([DisplayInfo], shown: UInt32?)
    /// Upstream's stepping: `count` stops, `shown` counting from 1, their names (some may be empty).
    case stepper(count: Int, shown: Int, names: [String])
    case plain

    static func read(_ list: WindowList) -> DisplayPicker {
        if let displays = list.displays, displays.count > 1 {
            if let n = list.desktopDisplays, n == displays.count {
                // This fork's host on upstream's stops: the number indexes `displays`.
                let shown = list.desktopDisplay.flatMap { $0 >= 1 && $0 <= displays.count ? displays[$0 - 1].id : nil }
                return .buttons(displays, shown: shown)
            }
            if list.desktopDisplays == nil {
                // The fork's 0.5.1 hosts: `desktopDisplay` was a display ID.
                let shown = list.desktopDisplay.flatMap { id in displays.first { Int($0.id) == id }?.id }
                return .buttons(displays, shown: shown)
            }
        }
        if let n = list.desktopDisplays, n >= 2 {
            let shown = list.desktopDisplay.map { min(max($0, 1), n) } ?? 1
            let names = list.desktopDisplayNames.map { Array($0.prefix(n)) } ?? []
            return .stepper(count: n, shown: shown, names: names + Array(repeating: "", count: max(0, n - names.count)))
        }
        return .plain
    }

    /// The Virtual Desktop's stop, counting from 1, when the list has one in range (`WindowList.desktopVirtual`).
    static func virtualStop(_ list: WindowList) -> Int? {
        guard let v = list.desktopVirtual, let n = list.desktopDisplays, v >= 1, v <= n else { return nil }
        return v
    }

    /// The SF Symbol for a stop's button: a dashed screen for the Virtual Desktop.
    static func symbol(index: Int, virtual: Int?, on: Bool) -> String {
        if virtual == index + 1 { return DesktopDisplays.virtualSymbol }
        return on ? "display" : "display.2"
    }

    /// A button's help: the stop's size, none for the Virtual Desktop before it is made (0×0).
    static func help(_ d: DisplayInfo, index: Int, virtual: Int?) -> String {
        if virtual == index + 1 {
            return d.width > 0 ? "Stream Sill's Virtual Desktop (\(Int(d.width))×\(Int(d.height)))"
                               : "Stream Sill's Virtual Desktop (made when picked)"
        }
        return "Stream \(d.name) (\(Int(d.width))×\(Int(d.height)))"
    }

    /// "Display 1 · LG HDR 4K": the number keeps two monitors of one model apart. The Virtual Desktop's: "Virtual Desktop".
    static func title(_ d: DisplayInfo, index: Int, virtual: Int? = nil) -> String {
        if virtual == index + 1 { return DesktopDisplays.virtualDesktopName }
        let n = "Display \(index + 1)"
        return d.name.isEmpty || d.name.hasPrefix("Display ") || d.name.hasPrefix("display ") ? n : "\(n) · \(d.name)"
    }

    /// The stepper's label: "Desktop 2", as upstream's devices word it.
    static func stepperTitle(shown: Int, virtual: Int? = nil) -> String {
        shown == virtual ? DesktopDisplays.virtualLabel : "Desktop \(shown)"
    }

    /// The stepper's help: "Desktop 2 of 3 (DELL U2723QE). Click again for the next display."
    static func stepperHelp(count: Int, shown: Int, names: [String], streaming: Bool) -> String {
        let name = shown >= 1 && shown <= names.count ? names[shown - 1] : ""
        let at = "Desktop \(shown) of \(count)" + (name.isEmpty ? "" : " (\(name))")
        return streaming ? "\(at). Click for the next display." : "\(at). Stream the Mac's desktop; click again for the next display."
    }
}

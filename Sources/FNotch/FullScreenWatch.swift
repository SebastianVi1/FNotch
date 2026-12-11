import AppKit
import CoreGraphics
import FNotchCore

/// Reads the window list to see whether another app's window covers the built-in screen. Window
/// bounds need no permission; only window names would.
@MainActor
enum FullScreenWatch {
    /// The built-in screen's bounds in the window list's coordinates, nil without one.
    static var builtInBounds: CGRect? {
        let builtIn = NSScreen.screens.first { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
            else { return false }
            return CGDisplayIsBuiltin(id) != 0
        }
        guard let builtIn, let id = builtIn.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        else { return nil }
        return CGDisplayBounds(id)
    }

    /// The windows on screen now, from the system's window list.
    static func onScreenWindows() -> [OnScreenWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return [] }
        return list.compactMap { info in
            guard let pid = info[kCGWindowOwnerPID as String] as? Int32,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { return nil }
            return OnScreenWindow(ownerPID: pid, bounds: bounds, layer: layer)
        }
    }

    /// True when another app's window covers the built-in screen.
    static func isCovered() -> Bool {
        guard let bounds = builtInBounds else { return false }
        return FullScreenRule.someOtherAppCovers(bounds, in: onScreenWindows(), ownPID: getpid())
    }
}

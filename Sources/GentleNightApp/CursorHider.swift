import AppKit

/// Hides the system pointer without activating this app.
///
/// macOS ignores `CGDisplayHideCursor` from a background app, although it still returns success.
/// The window server honors it once the connection sets `SetsCursorInBackground`. That property is
/// private API, so it is looked up at run time; if it is missing, the pointer simply stays visible.
/// Hiding belongs to this process's connection, so macOS restores the pointer if the app dies.
@MainActor final class CursorHider {
    private(set) var isHidden = false
    private lazy var backgroundAllowed = Self.allowBackgroundHiding()

    func hide() {
        guard !isHidden, backgroundAllowed else { return }
        isHidden = CGDisplayHideCursor(CGMainDisplayID()) == .success
    }
    func show() {
        guard isHidden else { return }
        CGDisplayShowCursor(CGMainDisplayID()); isHidden = false
    }

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        // RTLD_DEFAULT, which Swift does not import.
        dlsym(UnsafeMutableRawPointer(bitPattern: -2), name).map { unsafeBitCast($0, to: type) }
    }
    private static func allowBackgroundHiding() -> Bool {
        typealias Connection = @convention(c) () -> Int32
        typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
        guard let connection = symbol("CGSMainConnectionID", as: Connection.self),
              let setProperty = symbol("CGSSetConnectionProperty", as: SetProperty.self) else { return false }
        return setProperty(connection(), connection(), "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
    }
    /// The window server's own view of the pointer, unlike the result of the hide call.
    static func systemPointerVisible() -> Bool? {
        typealias Visible = @convention(c) () -> Int32
        return symbol("CGCursorIsVisible", as: Visible.self).map { $0() != 0 }
    }

    /// Hides the real pointer for under a second. Sends no input and does not move the pointer.
    static func selfTest() -> Bool {
        let cursor = CursorHider()
        func visibleAfterSettling() -> Bool? {
            RunLoop.main.run(until: Date().addingTimeInterval(0.3)); return systemPointerVisible()
        }
        let before = visibleAfterSettling()
        if before != true {
            print("CURSOR SKIPPED: pointer already hidden, for example by typing, or its state is unavailable. Move the mouse and rerun.")
            return true
        }
        cursor.hide(); let during = visibleAfterSettling()
        cursor.show(); let after = visibleAfterSettling()
        let pass = during == false && after == true && !NSApplication.shared.isActive
        func text(_ value: Bool?) -> String { value.map { $0 ? "visible" : "hidden" } ?? "unknown" }
        print("CURSOR \(pass ? "PASS" : "FAIL"): background app; pointer \(text(before)) -> \(text(during)) -> \(text(after)).")
        return pass
    }
}

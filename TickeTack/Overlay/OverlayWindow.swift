import AppKit
import SwiftUI

/// A desktop-level, transparent, click-through window that covers one screen (requirements 1.2, 1.3, 1.5–1.7).
///
/// The window sits one level above the desktop picture, so it draws above the wallpaper and below desktop icons and
/// every application window. It joins all Spaces without moving, stays out of window cycling and the Window menu, and
/// passes every mouse event through. Only the hosted SwiftUI content is drawn.
@MainActor
final class OverlayWindow: NSWindow {
    /// One level above the desktop picture and below the desktop icons.
    static let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)

    private static let screenNumberKey = NSDeviceDescriptionKey("NSScreenNumber")

    /// Creates a window covering `screen.frame` that hosts `content`; the window is not shown yet.
    ///
    /// - Parameters:
    ///   - screen: The display the window covers.
    ///   - content: The SwiftUI view drawn in the window.
    convenience init(screen: ScreenDescriptor, content: some View) {
        self.init(
            contentRect: CGRect(origin: .zero, size: screen.frame.size),
            styleMask: .borderless,
            backing: .buffered,
            defer: false,
            screen: Self.systemScreen(for: screen.displayID)
        )
        configure()
        let hostingView = NSHostingView(rootView: AnyView(content))
        hostingView.sizingOptions = []
        contentView = hostingView
        setFrame(screen.frame, display: false)
    }

    /// Creates the bare window; use ``init(screen:content:)`` to get a configured overlay.
    override init(
        contentRect: NSRect,
        styleMask style: NSWindow.StyleMask,
        backing backingStoreType: NSWindow.BackingStoreType,
        defer flag: Bool
    ) {
        super.init(contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
    }

    /// Unavailable: overlay windows are never decoded from a nib or storyboard.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    /// The window never takes keyboard focus.
    override var canBecomeKey: Bool { false }

    /// The window never becomes the main window.
    override var canBecomeMain: Bool { false }

    /// Moves the window to cover `screen.frame` and replaces the hosted view.
    ///
    /// - Parameters:
    ///   - screen: The display the window covers from now on.
    ///   - content: The SwiftUI view drawn in the window from now on.
    func update(screen: ScreenDescriptor, content: some View) {
        if let hostingView = contentView as? NSHostingView<AnyView> {
            hostingView.rootView = AnyView(content)
        }
        setFrame(screen.frame, display: true)
    }

    private func configure() {
        level = Self.desktopLevel
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        ignoresMouseEvents = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isExcludedFromWindowsMenu = true
    }

    private static func systemScreen(for displayID: CGDirectDisplayID) -> NSScreen? {
        NSScreen.screens.first { screen in
            (screen.deviceDescription[screenNumberKey] as? NSNumber)?.uint32Value == displayID
        }
    }
}

import AppKit

/// Falls back to assets/icon.png when run via `swift run` (no app bundle).
enum AppIcon {
    static let image: NSImage? = {
        if let url = Bundle.main.url(forResource: "icon", withExtension: "png"),
           let image = NSImage(contentsOf: url) { return image }
        return NSImage(contentsOfFile: "assets/icon.png")
    }()
}

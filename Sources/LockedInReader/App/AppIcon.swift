import AppKit

/// The app icon as an image. The built .app carries it as a resource; when run with
/// `swift run` there is no bundle, so fall back to assets/icon.png in the project folder.
enum AppIcon {
    static let image: NSImage? = {
        if let url = Bundle.main.url(forResource: "icon", withExtension: "png"),
           let image = NSImage(contentsOf: url) { return image }
        return NSImage(contentsOfFile: "assets/icon.png")
    }()
}

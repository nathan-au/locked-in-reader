import SwiftUI
import PDFKit

/// PDFKit wrapped for SwiftUI. External links are swallowed so the reader
/// can't be used to open a browser.
struct PDFReaderView: NSViewRepresentable {
    let url: URL
    let startPage: Int
    var onLoad: (Int) -> Void
    var onPageChange: (Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> PDFView {
        let view = FitPageView()
        view.autoScales = false
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = NSColor(white: 0.12, alpha: 1)
        view.delegate = context.coordinator
        view.onVisiblePageChange = { [weak coordinator = context.coordinator] in coordinator?.parent.onPageChange($0) }

        if let doc = PDFDocument(url: url) {
            view.document = doc
            onLoad(doc.pageCount)
            if startPage > 0, startPage < doc.pageCount, let page = doc.page(at: startPage) {
                view.go(to: page)
            }
        }

        DispatchQueue.main.async { view.window?.makeFirstResponder(view) }
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, PDFViewDelegate {
        var parent: PDFReaderView
        init(_ parent: PDFReaderView) { self.parent = parent }

        // Implementing this suppresses the default behavior of opening the URL.
        func pdfViewWillClick(onLink sender: PDFView, with url: URL) {}
    }
}

/// Sizes the first page to fit entirely on screen (height or width, whichever
/// is tighter) and refits when the window size changes. Pinch/zoom still works.
/// Also keeps PDFKit's internal scroll bars switched off.
final class FitPageView: PDFView {
    private var lastFittedSize = NSSize.zero
    private var edgeInsets = NSEdgeInsets()
    /// Screen points reserved above and below the page for the neighbours' edges.
    private let neighbourPeek: CGFloat = 40
    private var observed: [NSScrollView] = []
    private var observations: [NSKeyValueObservation] = []
    private var scrollObservers: [NSObjectProtocol] = []
    private var lastReportedPage = -1

    /// Called live while scrolling (PDFView's own page-changed notification
    /// only fires once scrolling settles).
    var onVisiblePageChange: ((Int) -> Void)?

    /// Left/right arrows turn pages; up/down keep PDFKit's default scrolling.
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: turnPage(by: -1)
        case 124: turnPage(by: 1)
        default: super.keyDown(with: event)
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        hideScrollers()
        DispatchQueue.main.async { [weak self] in self?.hideScrollers() }
    }

    override func layout() {
        super.layout()
        hideScrollers()
        applyEdgeInsets()
        guard bounds.size != lastFittedSize, bounds.height > 0, bounds.width > 0,
              let page = document?.page(at: 0) else { return }
        lastFittedSize = bounds.size

        let box = page.bounds(for: displayBox)
        guard box.width > 0, box.height > 0 else { return }
        // Leave room above and below so the edges of the neighbouring pages show.
        let fit = min((bounds.height - 2 * neighbourPeek) / box.height, (bounds.width - 12) / box.width)
        minScaleFactor = fit
        maxScaleFactor = fit
        scaleFactor = fit

        // Pad above the first page and below the last so they can be centred too,
        // giving them the same gap as every other page.
        func inset(for index: Int) -> CGFloat {
            guard let p = document?.page(at: index) else { return 0 }
            return max(0, (bounds.height - p.bounds(for: displayBox).height * fit) / 2)
        }
        edgeInsets = NSEdgeInsets(top: inset(for: 0), left: 0,
                                  bottom: inset(for: (document?.pageCount ?? 1) - 1), right: 0)
        applyEdgeInsets()
        if let current = currentPage {
            showCentered(current)
            // The document view may not be laid out yet on first show; centre again once it is.
            DispatchQueue.main.async { [weak self] in self?.showCentered(current) }
        }
    }

    /// Zoom is fixed; swallow pinch and double-tap zoom gestures.
    override func magnify(with event: NSEvent) {}
    override func smartMagnify(with event: NSEvent) {}

    /// Scrolls so the whole page sits vertically centred, with equal slivers of
    /// the previous and next pages visible above and below it. This drives the
    /// internal clip view directly because go(to: PDFDestination) clamps to the
    /// page and always lines the page's top edge up with the top of the view.
    private func showCentered(_ page: PDFPage) {
        var scrollViews: [NSScrollView] = []
        collectScrollViews(in: self, into: &scrollViews)
        guard let scroll = scrollViews.first, let docView = scroll.documentView else { return }
        let pageRect = docView.convert(convert(page.bounds(for: displayBox), from: page), from: self)
        let clip = scroll.contentView
        let wanted = NSRect(x: pageRect.midX - clip.bounds.width / 2,
                            y: pageRect.midY - clip.bounds.height / 2,
                            width: clip.bounds.width, height: clip.bounds.height)
        clip.scroll(to: clip.constrainBoundsRect(wanted).origin)
        scroll.reflectScrolledClipView(clip)
    }

    private func turnPage(by delta: Int) {
        guard let doc = document,
              let here = page(for: CGPoint(x: bounds.midX, y: bounds.midY), nearest: true),
              let target = doc.page(at: doc.index(for: here) + delta) else { return }
        showCentered(target)
    }

    /// PDFKit hosts an NSScrollView internally and can switch its bars back on
    /// (e.g. after zooming or loading), so watch the flags and force them off.
    /// Scrolling itself still works without the bars.
    private func hideScrollers() {
        var found: [NSScrollView] = []
        collectScrollViews(in: self, into: &found)
        for scroll in found {
            if scroll.hasVerticalScroller { scroll.hasVerticalScroller = false }
            if scroll.hasHorizontalScroller { scroll.hasHorizontalScroller = false }
            guard !observed.contains(where: { $0 === scroll }) else { continue }
            observed.append(scroll)
            scroll.contentView.postsBoundsChangedNotifications = true
            scrollObservers.append(NotificationCenter.default.addObserver(
                forName: NSView.boundsDidChangeNotification, object: scroll.contentView, queue: .main
            ) { [weak self] _ in self?.reportVisiblePage() })
            observations.append(scroll.observe(\.hasVerticalScroller, options: [.new]) { sv, change in
                if change.newValue == true { sv.hasVerticalScroller = false }
            })
            observations.append(scroll.observe(\.hasHorizontalScroller, options: [.new]) { sv, change in
                if change.newValue == true { sv.hasHorizontalScroller = false }
            })
        }
    }

    private func reportVisiblePage() {
        guard let doc = document,
              let page = page(for: CGPoint(x: bounds.midX, y: bounds.midY), nearest: true) else { return }
        let index = doc.index(for: page)
        guard index != lastReportedPage else { return }
        lastReportedPage = index
        onVisiblePageChange?(index)
    }

    private func applyEdgeInsets() {
        var found: [NSScrollView] = []
        collectScrollViews(in: self, into: &found)
        for scroll in found {
            // Only write on change: setting insets re-triggers layout(), which would recurse forever.
            if scroll.automaticallyAdjustsContentInsets { scroll.automaticallyAdjustsContentInsets = false }
            let c = scroll.contentInsets
            if c.top != edgeInsets.top || c.bottom != edgeInsets.bottom || c.left != edgeInsets.left || c.right != edgeInsets.right {
                scroll.contentInsets = edgeInsets
            }
        }
    }

    private func collectScrollViews(in view: NSView, into result: inout [NSScrollView]) {
        for sub in view.subviews {
            if let scroll = sub as? NSScrollView { result.append(scroll) }
            collectScrollViews(in: sub, into: &result)
        }
    }
}

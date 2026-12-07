import Foundation
import Combine

/// Single source of truth for the app: which screen we're on and the running timer.
@MainActor
final class AppModel: ObservableObject {
    enum Phase { case setup, reading }

    @Published var pdfURL: URL?
    static let minMinutes = 1
    static let maxMinutes = 180

    /// 0 means "no valid duration entered yet"; anything else is clamped to the allowed range.
    @Published var durationMinutes = 15 {
        didSet {
            // Only reassign when out of range: assigning inside a @Published didSet re-enters it.
            guard durationMinutes != 0 else { return }
            let clamped = min(max(durationMinutes, Self.minMinutes), Self.maxMinutes)
            if clamped != durationMinutes { durationMinutes = clamped }
        }
    }

    @Published private(set) var phase: Phase = .setup
    @Published private(set) var remaining: TimeInterval = 0
    @Published private(set) var timeUp = false

    private(set) var session: ActiveSession?
    @Published private(set) var currentPage = 0
    @Published private(set) var totalPages = 0
    private var ticker: Timer?

    var canStart: Bool {
        pdfURL != nil && durationMinutes > 0
    }

    var startPage: Int {
        guard let url = session?.pdfURL else { return 0 }
        return SessionStore.lastPage(for: url)
    }

    // MARK: Lifecycle

    func restoreIfNeeded() {
        guard let saved = SessionStore.loadActive() else { return }
        if saved.isExpired || !FileManager.default.fileExists(atPath: saved.pdfPath) {
            SessionStore.clearActive()
            return
        }
        session = saved
        beginReading()
    }

    func startSession() {
        guard canStart, let url = pdfURL else { return }
        let now = Date()
        let new = ActiveSession(
            pdfPath: url.path,
            startDate: now,
            endDate: now.addingTimeInterval(TimeInterval(durationMinutes * 60))
        )
        SessionStore.saveActive(new)
        session = new
        beginReading()
    }

    private func beginReading() {
        timeUp = false
        phase = .reading
        tick()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard let session else { return }
        remaining = session.endDate.timeIntervalSinceNow
        timeUp = remaining <= 0
    }

    func finishSession() {
        guard timeUp else { return }
        finish()
    }

    private func finish() {
        guard phase == .reading, let session else { return }
        ticker?.invalidate()
        ticker = nil
        SessionStore.saveLastPage(currentPage, for: session.pdfURL)
        SessionStore.clearActive()
        self.session = nil
        phase = .setup
    }

    // MARK: Reader callbacks

    func documentLoaded(pageCount: Int) {
        totalPages = pageCount
    }

    func pageChanged(to index: Int) {
        currentPage = index
        if let url = session?.pdfURL { SessionStore.saveLastPage(index, for: url) }
    }
}

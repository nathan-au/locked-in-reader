import Foundation
import Combine

struct SessionSummary {
    var pdfName: String
    var elapsed: TimeInterval
}

/// Single source of truth for the app: which screen we're on, the running
/// and the running timer.
@MainActor
final class AppModel: ObservableObject {
    enum Phase { case setup, reading, done }

    // Setup inputs
    @Published var pdfURL: URL?
    @Published var durationMinutes = 45

    // Runtime state
    @Published private(set) var phase: Phase = .setup
    @Published private(set) var remaining: TimeInterval = 0
    @Published private(set) var timeUp = false
    @Published private(set) var summary: SessionSummary?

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

    /// Resume a persisted session if one is still running; discard it if it has expired.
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
        summary = nil
        phase = .reading
        tick()
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard let session else { return }
        remaining = max(0, session.endDate.timeIntervalSinceNow)
        if remaining <= 0 {
            // Stay locked on the reader until the user presses the finish button.
            ticker?.invalidate()
            ticker = nil
            timeUp = true
        }
    }

    /// Called from the "Finish" button once the timer has run out.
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
        summary = SessionSummary(
            pdfName: session.pdfURL.lastPathComponent,
            elapsed: min(Date().timeIntervalSince(session.startDate), session.endDate.timeIntervalSince(session.startDate))
        )
        self.session = nil
        phase = .done
    }

    func newSession() {
        summary = nil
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

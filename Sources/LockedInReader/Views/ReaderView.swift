import SwiftUI

/// The locked screen: the PDF, a dim countdown.
struct ReaderView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if let session = model.session {
                PDFReaderView(
                    url: session.pdfURL,
                    startPage: model.startPage,
                    onLoad: { model.documentLoaded(pageCount: $0) },
                    onPageChange: { model.pageChanged(to: $0) })
            }

            VStack(alignment: .trailing, spacing: 2) {
                Text(model.timeUp ? "Time's up" : format(model.remaining))
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                if model.totalPages > 0 {
                    Text("\(model.currentPage + 1) / \(model.totalPages)")
                        .font(.system(size: 13, design: .monospaced))
                }
                if model.timeUp {
                    Button("Finish session") { model.finishSession() }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
            }
            .foregroundStyle(.white.opacity(0.55))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
            .padding(14)
            .allowsHitTesting(model.timeUp)
        }
    }

    private func format(_ t: TimeInterval) -> String {
        let total = Int(t.rounded(.up))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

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
                Text(format(model.remaining))
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                if model.totalPages > 0 {
                    Text("\(model.currentPage + 1)/\(model.totalPages)")
                        .font(.system(size: 13, design: .monospaced))
                }
                if model.timeUp {
                    Button("Exit Session") { model.finishSession() }
                        .keyboardShortcut(.defaultAction)
                        .controlSize(.large)
                        .padding(.top, 8)
                }
            }
            .foregroundStyle(.white.opacity(0.55))
            .padding(.horizontal, 10)
            .padding(.top, 6)
            // The timer text has built-in space above it, so the button needs extra room
            // below to make the gap at the bottom look the same as the one at the top.
            .padding(.bottom, model.timeUp ? 10 : 6)
            .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
            .padding(14)
            .allowsHitTesting(model.timeUp)
        }
        .fontDesign(.monospaced)
    }

    private func format(_ t: TimeInterval) -> String {
        let total = Int(t.rounded(.up))   // rounds toward zero for negatives
        let sign = total < 0 ? "-" : ""
        let a = abs(total)
        let h = a / 3600, m = (a % 3600) / 60, s = a % 60
        return sign + (h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s))
    }
}

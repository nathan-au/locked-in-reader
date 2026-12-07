import SwiftUI
import AppKit

/// A titled box with a flat fill and no border. GroupBox's border renders as a
/// light, fuzzy edge on dark windows.
private struct Section<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct SetupView: View {
    @ObservedObject var model: AppModel
    private let presets = [15, 25, 45, 60, 90]
    @FocusState private var durationFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Locked In Reader").font(.largeTitle.bold())
            Text("Your Mac stays locked to this PDF until the timer ends.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Section("PDF") {
                HStack {
                    Text(model.pdfURL?.lastPathComponent ?? "No file chosen")
                        .lineLimit(1).truncationMode(.middle)
                        .foregroundStyle(model.pdfURL == nil ? .secondary : .primary)
                    Spacer()
                    Button("Choose…", action: choosePDF)
                }.padding(6)
            }

            Section("Duration") {
                HStack {
                    ForEach(presets, id: \.self) { m in
                        Button("\(m)m") { model.durationMinutes = m }
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.accentColor, lineWidth: 2)
                                    .opacity(model.durationMinutes == m ? 1 : 0))
                    }
                    Spacer()
                    TextField("Minutes", value: $model.durationMinutes, format: .number)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .focused($durationFocused)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .frame(width: 70)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(durationFocused ? Color.accentColor : Color.secondary.opacity(0.4),
                                        lineWidth: durationFocused ? 2 : 1))
                    Text("min")
                }.padding(6)
            }

            HStack {
                Spacer()
                Button("Start") { confirmAndStart() }
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
                    .disabled(!model.canStart)
            }
        }
        .padding(28)
        .frame(width: 560)
    }

    private func choosePDF() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK { model.pdfURL = panel.url }
    }

    private func confirmAndStart() {
        let alert = NSAlert()
        alert.messageText = "Lock your Mac for \(model.durationMinutes) minutes?"
        alert.informativeText = "You won't be able to switch apps or quit until the timer ends."
        alert.addButton(withTitle: "Confirm")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { model.startSession() }
    }
}

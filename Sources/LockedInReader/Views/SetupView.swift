import SwiftUI
import AppKit

struct SetupView: View {
    @ObservedObject var model: AppModel
    private let presets = [15, 25, 45, 60, 90]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Locked In Reader").font(.largeTitle.bold())
            Text("Your Mac stays locked to this PDF until the timer ends.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            GroupBox("PDF") {
                HStack {
                    Text(model.pdfURL?.lastPathComponent ?? "No file chosen")
                        .lineLimit(1).truncationMode(.middle)
                        .foregroundStyle(model.pdfURL == nil ? .secondary : .primary)
                    Spacer()
                    Button("Choose…", action: choosePDF)
                }.padding(6)
            }

            GroupBox("Duration") {
                HStack {
                    ForEach(presets, id: \.self) { m in
                        Button("\(m)m") { model.durationMinutes = m }
                            .buttonStyle(.bordered)
                            .tint(model.durationMinutes == m ? .accentColor : nil)
                    }
                    Spacer()
                    TextField("Minutes", value: $model.durationMinutes, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 70)
                    Text("min")
                }.padding(6)
            }

            HStack {
                Spacer()
                Button("Start locked session") { confirmAndStart() }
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
        alert.addButton(withTitle: "Lock in")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { model.startSession() }
    }
}

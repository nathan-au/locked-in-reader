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
    @State private var durationText: String

    init(model: AppModel) {
        self.model = model
        _durationText = State(initialValue: String(model.durationMinutes))
    }
    private let presets = [1, 5, 10, 15, 30, 45]
    @FocusState private var durationFocused: Bool

    /// Slider stops: 1-minute steps up to 15, 5-minute steps up to 60, then 15-minute
    /// steps up to 3 hours. Fine control where short sessions live, coarse for long ones.
    static let sliderStops: [Int] = Array(1...15) + Array(stride(from: 20, through: 60, by: 5))
        + Array(stride(from: 75, through: 180, by: 15))

    /// Minute labels under the slider, placed at the matching stop so the uneven spacing is visible.
    private var sliderLabels: some View {
        let stops = Self.sliderStops
        let labels = [1, 15, 30, 60, 120, 180]
        let trackInset: CGFloat = 9   // the thumb keeps the track off the control's edges
        return GeometryReader { geo in
            ForEach(labels, id: \.self) { minutes in
                if let index = stops.firstIndex(of: minutes) {
                    let x = trackInset + (geo.size.width - 2 * trackInset) * CGFloat(index) / CGFloat(stops.count - 1)
                    Text("\(minutes)")
                        .font(.caption2).foregroundStyle(.secondary)
                        .fixedSize()
                        .position(x: x, y: geo.size.height / 2)
                }
            }
        }
        .frame(height: 12)
    }

    /// Slider position for the current duration (nearest stop, so typed values still show up).
    private var sliderIndex: Binding<Double> {
        Binding(
            get: {
                let stops = Self.sliderStops
                let nearest = stops.indices.min { abs(stops[$0] - model.durationMinutes) < abs(stops[$1] - model.durationMinutes) }
                return Double(nearest ?? 0)
            },
            set: { model.durationMinutes = Self.sliderStops[Int($0.rounded())] })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                if let icon = AppIcon.image {
                    Image(nsImage: icon).resizable().frame(width: 72, height: 72)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Locked In Reader").font(.largeTitle.bold())
                    Text("Your Mac stays locked to this PDF until the timer ends.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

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
                VStack(spacing: 10) {
                HStack {
                    ForEach(presets, id: \.self) { m in
                        Button { model.durationMinutes = m } label: {
                            Text("\(m)")
                                .frame(width: 28, height: 16, alignment: .center)
                        }
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.accentColor, lineWidth: 2)
                                    .opacity(model.durationMinutes == m ? 1 : 0))
                    }
                    Spacer()
                    TextField("", text: $durationText)
                        .textFieldStyle(.plain)
                        .multilineTextAlignment(.trailing)
                        .focused($durationFocused)
                        .onChange(of: durationText) { text in
                            // Digits only, capped at the maximum; an empty or zero entry disables Start.
                            var digits = String(text.filter(\.isNumber).prefix(4))
                            if let n = Int(digits), n > AppModel.maxMinutes { digits = String(AppModel.maxMinutes) }
                            if digits != text { durationText = digits }
                            model.durationMinutes = Int(digits) ?? 0
                        }
                        .onChange(of: durationFocused) { focused in
                            if !focused, model.durationMinutes < AppModel.minMinutes {
                                model.durationMinutes = AppModel.minMinutes
                            }
                        }
                        .onChange(of: model.durationMinutes) { minutes in
                            // Keep the field in step with the slider and presets.
                            if minutes > 0, Int(durationText) != minutes { durationText = String(minutes) }
                        }
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .frame(width: 70)
                        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(durationFocused ? Color.accentColor : Color.secondary.opacity(0.4),
                                        lineWidth: durationFocused ? 2 : 1))
                    Text(model.durationMinutes == 1 ? "min" : "mins")
                }
                VStack(spacing: 2) {
                    Slider(value: sliderIndex, in: 0...Double(Self.sliderStops.count - 1), step: 1)
                    sliderLabels
                }
                }.padding(6)
            }

            HStack {
                Spacer()
                Button("Start Session") { confirmAndStart() }
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
                    .disabled(!model.canStart)
            }
        }
        .padding(28)
        .frame(width: 560)
        .fontDesign(.monospaced)
    }

    private func choosePDF() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK { model.pdfURL = panel.url }
    }

    private func confirmAndStart() {
        let alert = NSAlert()
        alert.messageText = "Lock your Mac for \(model.durationMinutes) \(model.durationMinutes == 1 ? "minute" : "minutes")?"
        alert.informativeText = "You won't be able to switch apps or quit until the timer ends."
        alert.addButton(withTitle: "Confirm")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn { model.startSession() }
    }
}

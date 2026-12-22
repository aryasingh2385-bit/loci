import SwiftUI

/// Enter latitude/longitude directly, or paste coordinates in any common format.
struct ManualEntryView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @Environment(\.dismiss) private var dismiss

    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var pasteText = ""
    @FocusState private var focus: Field?

    private enum Field { case latitude, longitude, paste }

    private var latitude: Double? { CoordinateParser.parseComponent(latitudeText, isLatitude: true) }
    private var longitude: Double? { CoordinateParser.parseComponent(longitudeText, isLatitude: false) }

    private var coordinate: GeoCoordinate? {
        guard let latitude, let longitude else { return nil }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Panel {
                        SheetSectionHeader(title: "Decimal degrees")
                        field("Latitude", hint: "−90 to 90", text: $latitudeText, valid: latitude != nil, field: .latitude)
                        field("Longitude", hint: "−180 to 180", text: $longitudeText, valid: longitude != nil, field: .longitude)
                    }

                    Panel {
                        SheetSectionHeader(title: "Paste any format")
                        TextField("37.3349, -122.0090  ·  40°41'21\"N 74°2'40\"W  ·  map link", text: $pasteText, axis: .vertical)
                            .font(.system(.body, design: .monospaced))
                            .lineLimit(1...3)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .focused($focus, equals: .paste)
                            .onChange(of: pasteText) { _, newValue in
                                if let parsed = CoordinateParser.parse(newValue) {
                                    latitudeText = String(format: "%.6f", parsed.latitude)
                                    longitudeText = String(format: "%.6f", parsed.longitude)
                                }
                            }
                        if !pasteText.isEmpty {
                            Label(CoordinateParser.parse(pasteText) != nil ? "Recognised — fields updated" : "Not recognised yet",
                                  systemImage: CoordinateParser.parse(pasteText) != nil ? "checkmark.circle.fill" : "questionmark.circle")
                                .font(.footnote)
                                .foregroundStyle(CoordinateParser.parse(pasteText) != nil ? Theme.accent : .secondary)
                        }
                    }

                    if let coordinate {
                        Text(coordinate.dmsString)
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .transition(.opacity)
                    }

                    VStack(spacing: 10) {
                        Button {
                            apply(simulate: true)
                        } label: {
                            Label(simulation.isActive ? "Show & Move Simulation" : "Show & Start Simulation", systemImage: "location.fill")
                        }
                        .buttonStyle(PrimaryButtonStyle())

                        Button {
                            apply(simulate: false)
                        } label: {
                            Label("Show on Map", systemImage: "map")
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                    .disabled(coordinate == nil)
                    .opacity(coordinate == nil ? 0.45 : 1)
                }
                .padding(20)
                .animation(.easeInOut(duration: 0.2), value: coordinate)
            }
            .navigationTitle("Enter Coordinates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if let current = simulation.location?.coordinate.geo ?? model.selection {
                        Button("Use Current") {
                            latitudeText = String(format: "%.6f", current.latitude)
                            longitudeText = String(format: "%.6f", current.longitude)
                        }
                    }
                }
            }
        }
        .onAppear {
            if let selection = model.selection {
                latitudeText = String(format: "%.6f", selection.latitude)
                longitudeText = String(format: "%.6f", selection.longitude)
            }
        }
    }

    private func field(_ title: String, hint: String, text: Binding<String>, valid: Bool, field: Field) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.medium))
                .frame(width: 88, alignment: .leading)
            TextField(hint, text: text)
                .keyboardType(.numbersAndPunctuation)
                .font(.system(.body, design: .monospaced))
                .autocorrectionDisabled()
                .focused($focus, equals: field)
                .submitLabel(field == .latitude ? .next : .done)
                .onSubmit { focus = field == .latitude ? .longitude : nil }
            Image(systemName: valid ? "checkmark.circle.fill" : (text.wrappedValue.isEmpty ? "circle" : "exclamationmark.circle.fill"))
                .foregroundStyle(valid ? Theme.accent : (text.wrappedValue.isEmpty ? Color.secondary : Theme.danger))
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func apply(simulate: Bool) {
        guard let coordinate else { return }
        model.select(coordinate)
        if simulate {
            simulation.startFixed(at: coordinate)
            model.addRecent(name: coordinate.decimalString, address: nil, coordinate: coordinate)
            model.showToast("Simulating \(coordinate.decimalString)", symbol: "location.fill")
        }
        dismiss()
    }
}

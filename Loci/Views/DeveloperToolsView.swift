import CoreLocation
import SwiftUI
import UIKit

/// Status of both location feeds, GPX export for Xcode, and iOS Simulator commands.
struct DeveloperToolsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var device: DeviceLocationMonitor
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?" }

    private var target: GeoCoordinate? { simulation.location?.coordinate.geo ?? model.selection }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Button {
                        model.activeSheet = .deviceSetup
                    } label: {
                        HStack {
                            Text("Whole iPhone setup")
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.secondary)
                        }
                        .font(.body.weight(.medium))
                        .padding(16)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Toggle(isOn: $simulation.wobble) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Natural wobble").font(.body.weight(.medium))
                            Text("A parked location drifts a few metres, like real GPS.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.toggle)
                    .padding(16)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    Toggle(isOn: $simulation.batterySaver) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Battery saver").font(.body.weight(.medium))
                            Text("While parked, updates every few seconds instead of every second.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .tint(Theme.toggle)
                    .padding(16)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    feeds
                    exportSection
                    simulatorSection
                    logSection
                    explainer
                }
                .padding(20)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    // MARK: Feeds

    private var feeds: some View {
        Panel {
            SheetSectionHeader(title: "Location feeds")
            feedRow(title: "In-app simulation",
                    symbol: "location.fill",
                    status: simulation.isActive ? (simulation.mode == .route ? "Route" : "Fixed") : "Off",
                    active: simulation.isActive,
                    detail: simulation.location?.coordinate.geo.decimalString ?? "Start a simulation from the main screen")
            Divider().overlay(Theme.stroke)
            feedRow(title: "Whole-iPhone engine",
                    symbol: "iphone.radiowaves.left.and.right",
                    status: deviceWide.isEnabled ? deviceWide.status.title : "Off",
                    active: deviceWide.status == .active,
                    detail: deviceWide.lastSent?.decimalString ?? (deviceWide.isIncludedInBuild ? "Not sending" : "Not included in this build"))
            Button("Whole-iPhone Setup") { model.activeSheet = .deviceSetup }
                .buttonStyle(SecondaryButtonStyle())
            Divider().overlay(Theme.stroke)
            feedRow(title: "App signature",
                    symbol: "signature",
                    status: ExpiryReminder.expiry.map { ProvisioningProfile.remainingText(until: $0) } ?? "No expiry",
                    active: (ExpiryReminder.expiry?.timeIntervalSinceNow ?? .infinity) > 2 * 86400,
                    detail: "Loci \(appVersion) · " + (ExpiryReminder.expiry.map { "Renew by \($0.formatted(date: .abbreviated, time: .shortened))" }
                        ?? "No provisioning profile"))
            Divider().overlay(Theme.stroke)
            feedRow(title: "Device CoreLocation",
                    symbol: device.isSimulatedBySoftware ? "hammer.fill" : "antenna.radiowaves.left.and.right",
                    status: device.isSimulatedBySoftware ? "Xcode / Simulator" : device.authorizationText,
                    active: device.isSimulatedBySoftware,
                    detail: device.location?.coordinate.geo.decimalString ?? (device.isAuthorized ? "Waiting for a fix…" : "Location permission needed"))
            if device.isSimulatedBySoftware {
                Label("CoreLocation reports this fix as simulated by software — Xcode's Simulate Location or simctl is active.",
                      systemImage: "checkmark.seal.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.accent)
            }
            if !device.isAuthorized {
                Button(device.authorization == .denied ? "Open Settings" : "Allow Location Access") {
                    if device.authorization == .denied, let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    } else {
                        device.requestAccess()
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            if let error = device.lastError {
                Text(error).font(.caption).foregroundStyle(Theme.danger)
            }
        }
    }

    private func feedRow(title: String, symbol: String, status: String, active: Bool, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(active ? Theme.accent : .secondary)
                .frame(width: 34, height: 34)
                .background((active ? Theme.accent : Color.white).opacity(0.1), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(status)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? Theme.accent : .secondary)
        }
    }

    // MARK: Export

    private var exportSection: some View {
        Panel {
            SheetSectionHeader(title: "GPX for Xcode")
            if let target {
                let name = model.selection == target ? model.displayTitle : "Simulated Location"
                ShareLink(item: GPXExport.location(target, name: name), preview: SharePreview("\(name).gpx")) {
                    Label("Export current location", systemImage: "mappin.and.ellipse")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            if let draft = model.routeDraft {
                ShareLink(item: GPXExport(name: draft.name, contents: draft.gpx(speed: SpeedPreset.walk.metersPerSecond, useTimestamps: true)),
                          preview: SharePreview("\(draft.name).gpx")) {
                    Label("Export loaded route", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            if target == nil && model.routeDraft == nil {
                Text("Drop a pin or load a route first.").font(.subheadline).foregroundStyle(.secondary)
            }
            Text("AirDrop or save the file to your Mac, add it to your Xcode project, then choose it from Debug ▸ Simulate Location while the app runs.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Simulator

    private var simulatorSection: some View {
        Panel {
            SheetSectionHeader(title: "iOS Simulator (Terminal on your Mac)")
            if let target {
                commandRow(String(format: "xcrun simctl location booted set %.6f,%.6f", target.latitude, target.longitude))
            }
            if let draft = model.routeDraft, draft.points.count > 1 {
                let waypoints = draft.coordinates.prefix(50)
                    .map { String(format: "%.6f,%.6f", $0.latitude, $0.longitude) }
                    .joined(separator: " ")
                commandRow(String(format: "xcrun simctl location booted start --speed=%.1f %@", SpeedPreset.walk.metersPerSecond, waypoints))
            }
            commandRow("xcrun simctl location booted clear")
        }
    }

    private func commandRow(_ command: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(command)
                .font(.system(.caption, design: .monospaced))
                .lineLimit(3)
                .truncationMode(.middle)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                UIPasteboard.general.string = command
                model.showToast("Command copied", symbol: "terminal.fill")
            } label: {
                Image(systemName: "doc.on.doc").font(.footnote.weight(.semibold))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy command")
        }
        .padding(12)
        .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: Log

    private var logSection: some View {
        Panel {
            SheetSectionHeader(title: "Simulated updates")
            if simulation.log.isEmpty {
                Text("No updates yet.").font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(simulation.log.prefix(12)) { entry in
                    HStack {
                        Text(entry.location.timestamp, format: .dateTime.hour().minute().second())
                            .foregroundStyle(.secondary)
                        Text(entry.location.coordinate.geo.decimalString)
                        Spacer(minLength: 0)
                        if entry.location.speed > 0 {
                            Text(entry.location.speed.formattedSpeed).foregroundStyle(.secondary)
                        }
                    }
                    .font(.system(.caption2, design: .monospaced))
                    .lineLimit(1)
                }
            }
        }
    }

    private var explainer: some View {
        Panel {
            SheetSectionHeader(title: "How it works")
            Text("""
            “Loci only” moves this app's own map, status and update stream. No setup needed.

            “Whole iPhone” sends the same location to Apple's developer location service (the one Xcode's Simulate Location uses), so every app that reads location from iOS follows it. It needs Developer Mode, an RPPairing file and LocalDevVPN or Clash Mi — see Setup.

            Xcode's Simulate Location and simctl on the iOS Simulator also work, and Loci shows when they are active.
            """)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}

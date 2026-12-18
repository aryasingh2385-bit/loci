import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Guided setup for device-wide simulation, with live status for each requirement.
struct DeviceSetupView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var pairing: PairingStore
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    @State private var importing = false
    @State private var vpnApp: LoopbackTunnel.App?
    @State private var vpnConnected = false
    @State private var testing = false
    @State private var testResult: DeviceSimulationController.TestResult?
    @State private var importError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    intro
                    if !deviceWide.isIncludedInBuild { notInBuild }
                    step(1, title: "Developer Mode is on", done: nil,
                         detail: "Settings ▸ Privacy & Security ▸ Developer Mode, then restart. iOS doesn't let apps check this, so confirm it yourself.") {
                        Button("Open Settings") { openSettings() }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    step(2, title: "Pairing file imported", done: pairing.hasFile,
                         detail: pairingDetail) {
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                Button { importing = true } label: { Label("Import File", systemImage: "doc.badge.plus") }
                                    .buttonStyle(SecondaryButtonStyle())
                                Button { pasteFromClipboard() } label: { Label("Paste", systemImage: "doc.on.clipboard") }
                                    .buttonStyle(SecondaryButtonStyle())
                            }
                            if let importError {
                                Text(importError).font(.footnote).foregroundStyle(Theme.danger)
                            }
                            if pairing.hasFile {
                                Button("Remove Pairing File", role: .destructive) { pairing.remove() }
                                    .font(.footnote)
                            }
                        }
                    }
                    step(3, title: "\(vpnApp?.name ?? "LocalDevVPN") connected", done: vpnConnected,
                         detail: vpnApp.map { app in
                            vpnConnected ? "The loopback tunnel to \(deviceWide.resolvedHost) is up."
                                : app == .clashMi
                                ? "Add the loopback profile once, then tap Connect Clash Mi and come back to Loci. Loci also turns Clash Mi on by itself when you start a whole-iPhone simulation."
                                : "Tap Connect LocalDevVPN. It connects and switches back to Loci. Loci also does this by itself when you start a whole-iPhone simulation."
                         } ?? "Install the free LocalDevVPN app from the App Store. It routes \(deviceWide.resolvedHost) back into this iPhone. If it isn't available in your country, use Clash Mi.") {
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                LoopbackTunnel.openApp()
                            } label: {
                                Label(vpnApp.map { "Connect \($0.name)" } ?? "Get LocalDevVPN", systemImage: "network.badge.shield.half.filled")
                            }
                            .buttonStyle(SecondaryButtonStyle())
                            if vpnApp == nil {
                                Button("Get Clash Mi instead") { openURL(LoopbackTunnel.App.clashMi.appStoreURL) }
                                    .font(.footnote)
                            } else if vpnApp == .clashMi && !vpnConnected {
                                Button("Add Loopback Profile to Clash Mi") { openURL(LoopbackTunnel.App.clashMiProfileURL) }
                                    .font(.footnote)
                            }
                            HStack {
                                Text("Tunnel address").font(.footnote).foregroundStyle(.secondary)
                                TextField(LoopbackTunnel.defaultHost, text: $deviceWide.tunnelHost)
                                    .font(.system(.footnote, design: .monospaced))
                                    .keyboardType(.numbersAndPunctuation)
                                    .autocorrectionDisabled()
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                    }
                    step(4, title: "Connection test", done: testResult.map { $0 == .success },
                         detail: testDetail) {
                        Button {
                            Task {
                                testing = true
                                testResult = await deviceWide.testConnection()
                                testing = false
                            }
                        } label: {
                            HStack {
                                if testing { ProgressView().tint(.black) }
                                Text(testing ? "Testing…" : "Test Connection")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(testing || !deviceWide.canEnable)
                        .opacity(deviceWide.canEnable ? 1 : 0.45)
                    }
                    enableToggle
                    notes
                }
                .padding(20)
            }
            .navigationTitle("Whole-iPhone Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.propertyList, .xml, .data, .item]) { result in
                switch result {
                case .success(let url): runImport { try pairing.importFile(at: url) }
                case .failure(let error): importError = error.localizedDescription
                }
            }
            .onAppear(perform: refreshTunnel)
            .onChange(of: scenePhase) { _, phase in if phase == .active { refreshTunnel() } }
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    refreshTunnel()
                }
            }
        }
    }

    // MARK: Sections

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Simulate for every app")
                .font(.title2.weight(.bold))
            Text("Loci can send its simulated location to Apple's developer location service, the one Xcode uses. Every app that reads location from iOS then sees it. This is a developer feature: it needs Developer Mode and a one-time pairing file made on a computer (Windows works).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var notInBuild: some View {
        Label("This copy of Loci was built without the device engine (the idevice library). Install the IPA produced by the cloud build to use this feature.",
              systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(Theme.warning)
            .padding(14)
            .background(Theme.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var enableToggle: some View {
        Panel {
            Toggle(isOn: Binding(get: { deviceWide.isEnabled }, set: { newValue in
                if newValue { deviceWide.requestNotificationPermission() }
                deviceWide.isEnabled = newValue && deviceWide.canEnable
            })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apply simulation to whole iPhone").font(.subheadline.weight(.semibold))
                    Text(deviceWide.canEnable ? "Start Simulation will then move the location every app sees." : "Finish steps 2 and 3 first.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .tint(Theme.toggle)
            .disabled(!deviceWide.canEnable)
            Divider().overlay(Theme.stroke)
            Toggle(isOn: $deviceWide.disconnectVPNOnStop) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Disconnect VPN on Stop").font(.subheadline.weight(.semibold))
                    Text("After Stop Simulation, Loci opens LocalDevVPN or Clash Mi to disconnect it.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .tint(Theme.toggle)
        }
    }

    private var notes: some View {
        Panel {
            SheetSectionHeader(title: "Good to know")
            VStack(alignment: .leading, spacing: 8) {
                Label("Stop Simulation, or restarting the iPhone, returns every app to real GPS.", systemImage: "arrow.uturn.backward")
                Label("Apps can see that a location is simulated by developer tools. Some apps and games refuse it; Loci doesn't hide this.", systemImage: "eye")
                Label("If the test says the location service isn't available after a restart, the Developer Disk Image needs mounting again: open StikDebug once, or run “pymobiledevice3 mounter auto-mount” on your PC with the phone plugged in.", systemImage: "externaldrive.badge.exclamationmark")
                Label("The pairing file grants developer access to this iPhone. It stays inside Loci and is excluded from backups. Changing your passcode invalidates it.", systemImage: "lock.shield")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }

    private var pairingDetail: String {
        if pairing.hasFile, let date = pairing.importedAt {
            return "Imported \(date.formatted(date: .abbreviated, time: .shortened))."
        }
        return "On your PC, run idevice_pair with the iPhone plugged in and choose RPPairing. Send the file here with AirDrop, Files or email (“Open in Loci”), or copy its text and tap Paste."
    }

    private var testDetail: String {
        switch testResult {
        case .none: return "Opens the tunnel and Apple's location service without moving your location."
        case .success: return "Everything works. Turn on the switch below, then Start Simulation."
        case .failure(let message): return message
        }
    }

    // MARK: Step layout

    private func step<Content: View>(_ number: Int, title: String, done: Bool?, detail: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        Panel {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(done == true ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                        .frame(width: 30, height: 30)
                    if done == true {
                        Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(.black)
                    } else if done == false {
                        Text("\(number)").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                    } else {
                        Text("\(number)").font(.footnote.weight(.bold)).foregroundStyle(.primary)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(done == false && number == 4 ? Theme.danger : .secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            content()
        }
    }

    // MARK: Actions

    private func refreshTunnel() {
        vpnApp = LoopbackTunnel.installedApp
        let host = deviceWide.resolvedHost
        vpnConnected = LoopbackTunnel.isRouted(to: host)
    }

    private func pasteFromClipboard() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            importError = "The clipboard is empty. Copy the pairing file's text first."
            return
        }
        runImport { try pairing.importText(text) }
    }

    private func runImport(_ work: () throws -> Void) {
        do {
            try work()
            importError = nil
            testResult = nil
            model.showToast("Pairing file imported", symbol: "checkmark.seal.fill")
        } catch {
            importError = error.localizedDescription
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}

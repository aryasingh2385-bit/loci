import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Guided setup for the whole iPhone. One step is open at a time, and the next one
/// opens by itself when it's done.
struct DeviceSetupView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var pairing: PairingStore
    @EnvironmentObject private var phonePairing: PhonePairing
    @EnvironmentObject private var deviceWide: DeviceSimulationController
    @EnvironmentObject private var device: DeviceLocationMonitor
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    @AppStorage("loci.setup.developerMode") private var developerModeConfirmed = false
    @AppStorage("loci.setup.profileAdded") private var profileAdded = false

    @State private var developerModeOn: Bool?
    @State private var vpnInstalled = false
    @State private var vpnConnected = false
    /// A finished or later step the person opened by hand.
    @State private var opened: SetupProgress.Step?
    @State private var importing = false
    @State private var usingFile = false
    @State private var importError: String?
    @State private var testing = false
    @State private var testResult: DeviceSimulationController.TestResult?

    private var progress: SetupProgress {
        SetupProgress(developerModeOn: developerModeOn,
                      developerModeConfirmed: developerModeConfirmed,
                      paired: pairing.hasFile,
                      vpnConnected: vpnConnected,
                      tested: deviceWide.isSetUp)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    intro
                    if deviceWide.isIncludedInBuild {
                        ForEach(SetupProgress.Step.allCases, id: \.self) { row($0) }
                    } else {
                        notInBuild
                    }
                    if progress.current == nil { options }
                    notes
                }
                .padding(20)
                .animation(Theme.spring, value: progress)
                .animation(Theme.spring, value: opened)
                .animation(Theme.spring, value: phonePairing.state)
            }
            .navigationTitle("Whole iPhone setup")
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
            .onChange(of: scenePhase) { _, phase in if phase == .active { refresh() } }
            .onChange(of: progress.current) { _, _ in
                opened = nil
                testIfReady()
            }
            .onChange(of: pairing.importedAt) { _, _ in testResult = nil }
            .task {
                refresh()
                testIfReady()
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    refresh()
                }
            }
            .onDisappear { phonePairing.cancel() }
        }
    }

    // MARK: Sections

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let current = progress.current {
                Text("Step \(current.rawValue) of \(SetupProgress.Step.allCases.count)")
                    .font(.title2.weight(.bold))
                Text("You do this once. After that, your chosen place shows up in every app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Loci is ready").font(.title2.weight(.bold))
                Text("Close this, pick a place and tap Start.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 8)
    }

    private var notInBuild: some View {
        Label("This copy of Loci was built without the device engine (the idevice library). Install the IPA from the cloud build to use this feature.",
              systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(Theme.warning)
            .padding(14)
            .background(Theme.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var options: some View {
        Panel {
            Toggle(isOn: $deviceWide.disconnectVPNOnStop) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Turn off Clash Mi on Stop").font(.subheadline.weight(.semibold))
                    Text("Loci restores your real location, then opens Clash Mi to disconnect it.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .tint(Theme.toggle)
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Stop, or restarting the iPhone, brings your real location back.", systemImage: "arrow.uturn.backward")
            Label("Apps can tell that a location is simulated, and some refuse it.", systemImage: "eye")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding(.top, 8)
    }

    // MARK: Rows

    private func row(_ step: SetupProgress.Step) -> some View {
        let done = progress.isDone(step)
        let isOpen = (opened ?? progress.current) == step
        return Panel {
            Button {
                opened = isOpen ? nil : step
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(done ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                            .frame(width: 30, height: 30)
                        if done {
                            Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(.black)
                        } else {
                            Text("\(step.rawValue)").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                        }
                    }
                    Text(title(of: step))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isOpen || done ? .primary : .secondary)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(done ? "Done" : "Not done")
            if isOpen { content(of: step) }
        }
    }

    private func title(of step: SetupProgress.Step) -> String {
        switch step {
        case .developerMode: return "Turn on Developer Mode"
        case .pairing: return "Pair with this iPhone"
        case .vpn: return "Connect Clash Mi"
        case .test: return "Finish"
        }
    }

    @ViewBuilder
    private func content(of step: SetupProgress.Step) -> some View {
        switch step {
        case .developerMode: developerModeStep
        case .pairing: pairingStep
        case .vpn: vpnStep
        case .test: testStep
        }
    }

    private func detail(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func smallButton(_ title: String, role: ButtonRole? = nil, action: @escaping () -> Void) -> some View {
        Button(title, role: role, action: action)
            .font(.footnote.weight(.medium))
            .tint(.secondary)
            .frame(maxWidth: .infinity)
    }

    // MARK: Step 1

    @ViewBuilder
    private var developerModeStep: some View {
        detail("In Settings, go to Privacy & Security ▸ Developer Mode, near the bottom, and turn it on. The iPhone restarts. Unlock it and tap Turn On.")
        if !progress.isDone(.developerMode) {
            Button("Open Settings") { openSettings() }.buttonStyle(PrimaryButtonStyle())
            smallButton("It's already on") { developerModeConfirmed = true }
        }
    }

    // MARK: Step 2

    @ViewBuilder
    private var pairingStep: some View {
        switch phonePairing.state {
        case .starting:
            HStack(spacing: 10) {
                ProgressView()
                detail("Getting ready. Allow notifications and the local network if iOS asks.")
            }
        case .waiting(let retry):
            if retry { detail("That didn't work. Tap Loci in Settings again to get a new code.") }
            pairingGuide
            Button("Open Settings") { openSettings() }.buttonStyle(PrimaryButtonStyle())
            smallButton("Cancel") { phonePairing.cancel() }
        case .code(let code):
            Text(code)
                .font(.system(size: 44, weight: .bold, design: .monospaced))
                .tracking(6)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(code.map(String.init).joined(separator: " "))
            detail("Go back to Settings and type this code. Stay on that screen until it says Loci is paired.")
            smallButton("Cancel") { phonePairing.cancel() }
        case .idle, .failed:
            if case .failed(let message) = phonePairing.state { detail(message) }
            if pairing.hasFile {
                detail(pairedDetail)
            } else if PhonePairing.isSupported {
                detail("iOS shows Loci in Settings, and you type in a 6-digit code. You need Wi-Fi, but no computer.")
            }
            if PhonePairing.isSupported {
                if pairing.hasFile {
                    Button("Pair Again") { startPairing() }.buttonStyle(SecondaryButtonStyle())
                } else {
                    Button("Pair") { startPairing() }.buttonStyle(PrimaryButtonStyle())
                }
            }
            if usingFile || !PhonePairing.isSupported {
                fileControls
            } else {
                smallButton("Use a pairing file instead") { usingFile = true }
            }
            if pairing.hasFile {
                smallButton("Remove Pairing", role: .destructive) { pairing.remove() }
            }
        }
    }

    private var pairingGuide: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("In Settings, go to Privacy & Security ▸ Developer Mode.", systemImage: "1.circle")
            Label("Under Other Devices, tap Loci and enter your passcode.", systemImage: "2.circle")
            Label("A notification shows a 6-digit code. Type it in. If you miss it, it's also here in Loci.", systemImage: "3.circle")
            if !device.isAuthorized {
                Label("Allow location for Loci first, or iOS may pause it while you're in Settings.", systemImage: "location.slash")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    private var pairedDetail: String {
        guard let date = pairing.importedAt else { return "Paired." }
        return "Paired \(date.formatted(date: .abbreviated, time: .shortened)). Changing your passcode or resetting the iPhone undoes it."
    }

    private var fileControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            detail("Plug the iPhone into a PC and click Save pairing file in Loci Desktop. Send the file here and open it with Loci, or copy its text and tap Paste.")
            HStack(spacing: 10) {
                Button { importing = true } label: { Label("Import File", systemImage: "doc.badge.plus") }
                Button { pasteFromClipboard() } label: { Label("Paste", systemImage: "doc.on.clipboard") }
            }
            .buttonStyle(SecondaryButtonStyle())
            if let importError {
                Text(importError).font(.footnote).foregroundStyle(Theme.danger)
            }
        }
    }

    // MARK: Step 3

    @ViewBuilder
    private var vpnStep: some View {
        if vpnConnected {
            detail("Clash Mi is on.")
        } else if !vpnInstalled {
            detail("Loci needs this free app to reach the iPhone's own location service.")
            Button("Get Clash Mi") { LoopbackTunnel.openApp() }.buttonStyle(PrimaryButtonStyle())
        } else if !profileAdded {
            detail("Clash Mi opens with Loci's profile filled in. Save it, choose No Overwrite if it asks, and select it. Then come back here.")
            Button("Add Profile") {
                openURL(LoopbackTunnel.addProfileURL)
                profileAdded = true
            }
            .buttonStyle(PrimaryButtonStyle())
            smallButton("I already added it") { profileAdded = true }
        } else {
            detail("Allow the VPN if iOS asks, then come back here. If Clash Mi opens but stays off, select the Loci profile and turn it on there.")
            Button("Connect") { LoopbackTunnel.openApp() }.buttonStyle(PrimaryButtonStyle())
            smallButton("Add the profile again") { profileAdded = false }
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

    // MARK: Step 4

    @ViewBuilder
    private var testStep: some View {
        if testing {
            HStack(spacing: 10) {
                ProgressView()
                detail(deviceWide.imageProgress ?? "Checking the connection. This can take a minute.")
            }
        } else {
            switch testResult {
            case .failure(let message):
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .fixedSize(horizontal: false, vertical: true)
            case .success:
                detail("Everything works.")
            case nil:
                detail("Loci checks the connection and loads Apple's developer image if it's missing. Your location doesn't move.")
            }
            Button(testResult == nil ? "Test Connection" : "Test Again") { test() }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(!deviceWide.canEnable)
                .opacity(deviceWide.canEnable ? 1 : 0.45)
        }
    }

    // MARK: Actions

    private func refresh() {
        developerModeOn = DeveloperMode.isOn
        vpnInstalled = LoopbackTunnel.isAppInstalled
        vpnConnected = LoopbackTunnel.isRouted(to: deviceWide.resolvedHost)
    }

    /// The last step runs by itself the first time it's reached.
    private func testIfReady() {
        if progress.current == .test, testResult == nil { test() }
    }

    private func test() {
        guard !testing else { return }
        testing = true
        Task {
            testResult = await deviceWide.testConnection()
            testing = false
        }
    }

    private func startPairing() {
        importError = nil
        device.requestAccess()
        phonePairing.start(onWiFi: deviceWide.transport.wifiAvailable)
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
            usingFile = false
            model.showToast("Pairing file imported", symbol: "checkmark.seal.fill")
        } catch {
            importError = error.localizedDescription
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}

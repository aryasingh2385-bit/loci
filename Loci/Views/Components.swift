import Combine
import CoreLocation
import SwiftUI

/// The white pin that drops in with a bounce when a location is selected.
struct DroppedPin: View {
    @State private var dropped = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Circle()
                    .fill(Theme.accentGradient)
                    .frame(width: 38, height: 38)
                    .shadow(color: Theme.accentDeep.opacity(0.6), radius: 10, y: 4)
                Image(systemName: "mappin")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.black)
            }
            Rectangle()
                .fill(Theme.accentDeep)
                .frame(width: 3, height: 12)
            Ellipse()
                .fill(.black.opacity(0.45))
                .frame(width: dropped ? 14 : 6, height: 5)
                .blur(radius: 1)
        }
        .offset(y: dropped ? 0 : -40)
        .scaleEffect(dropped ? 1 : 0.6, anchor: .bottom)
        .opacity(dropped ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { dropped = true }
        }
    }
}

/// Pulsing dot that marks the simulated position, with a heading cone when moving.
struct SimulatedLocationDot: View {
    var course: CLLocationDirection
    var isPaused: Bool
    @State private var pulse = false

    init(course: CLLocationDirection, isPaused: Bool) {
        self.course = course
        self.isPaused = isPaused
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.accent.opacity(0.35))
                .frame(width: 70, height: 70)
                .scaleEffect(pulse ? 1 : 0.3)
                .opacity(pulse ? 0 : 1)
            if course >= 0 {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.accent)
                    .offset(y: -22)
                    .rotationEffect(.degrees(course))
            }
            Circle()
                .fill(.white)
                .frame(width: 24, height: 24)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
            Circle()
                .fill(isPaused ? Theme.warning : Color.black)
                .frame(width: 12, height: 12)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// Your real location on the map: a white dot with a black ring and a soft pulse.
struct MyLocationDot: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.25))
                .frame(width: 44, height: 44)
                .scaleEffect(pulse ? 1 : 0.4)
                .opacity(pulse ? 0 : 1)
            Circle()
                .fill(Color.black)
                .frame(width: 22, height: 22)
                .shadow(color: .black.opacity(0.4), radius: 3, y: 1)
            Circle()
                .fill(Color.white)
                .frame(width: 14, height: 14)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 2).repeatForever(autoreverses: false)) { pulse = true }
        }
        .accessibilityLabel("Your location")
    }
}

struct FavoriteMarker: View {
    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.black)
            .frame(width: 24, height: 24)
            .background(Theme.warning, in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2))
            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
    }
}

/// Small capsule label, e.g. "SIMULATING".
struct StatusPill: View {
    var text: String
    var symbol: String
    var color: Color = Theme.accent
    var pulsing = false
    @State private var on = false

    init(text: String, symbol: String, color: Color = Theme.accent, pulsing: Bool = false) {
        self.text = text
        self.symbol = symbol
        self.color = color
        self.pulsing = pulsing
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .opacity(pulsing ? (on ? 1 : 0.25) : 1)
            Image(systemName: symbol).font(.caption2.weight(.bold))
            Text(text).font(.caption.weight(.bold)).tracking(0.6)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.14), in: Capsule())
        .onAppear {
            guard pulsing else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatForever()) { on = true }
        }
    }
}

/// Labelled monospaced value with optional copy action.
struct CoordinateField: View {
    var label: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.caption2.weight(.semibold))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.callout, design: .monospaced).weight(.medium))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Icon-only shortcut in the bottom card. The title is read by VoiceOver.
struct QuickActionButton: View {
    var title: String
    var symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct ToastView: View {
    var toast: AppModel.Toast

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.symbol)
                .foregroundStyle(toast.isError ? Theme.danger : Theme.accent)
            Text(toast.message)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard(cornerRadius: 18)
    }
}

/// Section header used inside sheets.
struct SheetSectionHeader: View {
    var title: String
    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Rounded dark container for grouped content inside sheets.
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}


/// On-screen stick for walking around from the simulated spot. Drag the knob
/// in a direction; how far you push sets how fast you go, up to the chosen speed.
struct JoystickView: View {
    @EnvironmentObject private var simulation: SimulationEngine
    @State private var knob: CGSize = .zero
    @State private var speedIndex = 0

    private let radius: CGFloat = 52
    private let speeds: [(name: String, metresPerSecond: Double)] = [
        ("Walk", 1.4), ("Run", 3.2), ("Bike", 6), ("Drive", 15),
    ]
    private let ticker = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(Circle().strokeBorder(Theme.stroke, lineWidth: 1))
                    .frame(width: radius * 2 + 20, height: radius * 2 + 20)
                Circle()
                    .fill(Color.white)
                    .frame(width: 46, height: 46)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                    .offset(knob)
            }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        var v = value.translation
                        let length = (v.width * v.width + v.height * v.height).squareRoot()
                        if length > radius { v = CGSize(width: v.width / length * radius, height: v.height / length * radius) }
                        knob = v
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { knob = .zero }
                    }
            )

            Button {
                speedIndex = (speedIndex + 1) % speeds.count
            } label: {
                Text(speeds[speedIndex].name)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Speed: \(speeds[speedIndex].name). Tap to change.")
        }
        .onReceive(ticker) { _ in
            guard knob != .zero else { return }
            let push = min(1, (knob.width * knob.width + knob.height * knob.height).squareRoot() / radius)
            let speed = speeds[speedIndex].metresPerSecond * push
            let step = speed * 0.1
            let length = max(0.001, (knob.width * knob.width + knob.height * knob.height).squareRoot())
            simulation.nudge(east: Double(knob.width / length) * step,
                             north: Double(-knob.height / length) * step,
                             speed: speed)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Joystick")
    }
}

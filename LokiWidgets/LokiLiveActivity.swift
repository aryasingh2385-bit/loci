import ActivityKit
import SwiftUI
import WidgetKit

private enum Palette {
    static let teal = Color(red: 0.24, green: 0.83, blue: 0.78)
    static let indigo = Color(red: 0.36, green: 0.42, blue: 0.98)
    static let amber = Color(red: 1.0, green: 0.76, blue: 0.30)
    static let background = Color(red: 0.05, green: 0.06, blue: 0.09)
    static let gradient = LinearGradient(colors: [teal, indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
}

private extension LokiActivityAttributes.ContentState {
    var tint: Color {
        switch status {
        case .active: return Palette.teal
        case .paused, .finished: return Palette.amber
        case .connecting, .reconnecting, .needsDataOff: return Palette.amber
        }
    }

    var scopeLabel: String { wholeIPhone ? "Whole iPhone" : "Loki only" }
    var scopeIcon: String { wholeIPhone ? "iphone.radiowaves.left.and.right" : "app.badge" }
}

/// Counts up from the session start. Renders and ticks on its own, so the app
/// doesn't need to push updates every second.
private struct ElapsedText: View {
    let since: Date
    var body: some View {
        Text(timerInterval: since...Date.distantFuture, countsDown: false)
            .monospacedDigit()
    }
}

private struct StatusDot: View {
    let color: Color
    var body: some View {
        Circle().fill(color).frame(width: 7, height: 7)
            .shadow(color: color.opacity(0.8), radius: 3)
    }
}

private struct LokiGlyph: View {
    var size: CGFloat = 36
    var body: some View {
        ZStack {
            Circle().fill(Palette.gradient)
            Image(systemName: "location.fill")
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct LokiLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LokiActivityAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Palette.background.opacity(0.92))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        LokiGlyph(size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("LOKI").font(.caption2.weight(.heavy)).foregroundStyle(.secondary)
                            HStack(spacing: 4) {
                                StatusDot(color: state.tint)
                                Text(state.status.label).font(.caption.weight(.semibold)).foregroundStyle(state.tint)
                            }
                        }
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        ElapsedText(since: state.startedAt)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 90, alignment: .trailing)
                        Text("running").font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(state.place)
                            .font(.headline)
                            .lineLimit(1)
                        HStack {
                            Text(state.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            Spacer()
                            Label(state.scopeLabel, systemImage: state.scopeIcon)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Palette.teal)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "location.fill").foregroundStyle(Palette.gradient)
                    StatusDot(color: state.tint)
                }
                .padding(.leading, 2)
            } compactTrailing: {
                ElapsedText(since: state.startedAt)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(state.tint)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 52, alignment: .trailing)
            } minimal: {
                Image(systemName: "location.fill").foregroundStyle(state.tint)
            }
            .keylineTint(Palette.teal)
        }
    }
}

private struct LockScreenView: View {
    let state: LokiActivityAttributes.ContentState

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            LokiGlyph(size: 44)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    StatusDot(color: state.tint)
                    Text("LOKI · \(state.status.label.uppercased())")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(state.tint)
                }
                Text(state.place)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(state.detail)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                if let expiresAt = state.expiresAt {
                    HStack(spacing: 3) {
                        Image(systemName: "signature")
                        Text("Re-sign in")
                        Text(expiresAt, style: .relative)
                    }
                    .font(.caption2)
                    .foregroundStyle(expiresAt.timeIntervalSinceNow < 2 * 86400 ? Palette.amber : .white.opacity(0.45))
                    .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                ElapsedText(since: state.startedAt)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 110, alignment: .trailing)
                Label(state.scopeLabel, systemImage: state.scopeIcon)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Palette.teal)
            }
        }
        .padding(16)
    }
}

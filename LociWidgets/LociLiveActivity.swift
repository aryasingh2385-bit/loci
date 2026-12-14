import ActivityKit
import SwiftUI
import WidgetKit

/// Monochrome Live Activity: place, timer, and Active or Connecting. Nothing else.
private extension LociActivityAttributes.ContentState {
    var shortStatus: String {
        switch status {
        case .active: return "Active"
        case .paused: return "Paused"
        case .finished: return "Arrived"
        case .connecting: return "Connecting"
        // A drop means apps may see the real location, so say so plainly.
        case .reconnecting: return "Reconnecting"
        case .needsDataOff: return "Turn off mobile data"
        }
    }

    var isLive: Bool { status == .active }
}

/// Counts up from the session start. Ticks on its own, so the app doesn't push every second.
private struct ElapsedText: View {
    let since: Date
    var body: some View {
        Text(timerInterval: since...Date.distantFuture, countsDown: false)
            .monospacedDigit()
    }
}

private struct StatusLabel: View {
    let state: LociActivityAttributes.ContentState
    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(state.isLive ? Color.white : Color.white.opacity(0.4))
                .frame(width: 6, height: 6)
            Text(state.shortStatus)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(state.isLive ? Color.white : Color.white.opacity(0.55))
    }
}

struct LociLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LociActivityAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.9))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    StatusLabel(state: state).padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ElapsedText(since: state.startedAt)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 80, alignment: .trailing)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(state.place)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 6)
                }
            } compactLeading: {
                Circle()
                    .fill(state.isLive ? Color.white : Color.white.opacity(0.4))
                    .frame(width: 7, height: 7)
                    .padding(.leading, 4)
            } compactTrailing: {
                ElapsedText(since: state.startedAt)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 50, alignment: .trailing)
            } minimal: {
                Circle()
                    .fill(state.isLive ? Color.white : Color.white.opacity(0.4))
                    .frame(width: 7, height: 7)
            }
            .keylineTint(.white)
        }
    }
}

private struct LockScreenView: View {
    let state: LociActivityAttributes.ContentState

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(state.place)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                StatusLabel(state: state)
            }
            Spacer(minLength: 8)
            ElapsedText(since: state.startedAt)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 100, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}

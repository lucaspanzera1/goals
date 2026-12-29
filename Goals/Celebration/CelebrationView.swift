import SwiftUI
import UIKit

/// Full screen, colors inverted against the theme, big type. Closes with a tap
/// or by itself after 2.5 s (with VoiceOver on, only with a tap, so it can be read).
/// Reduce Motion: a plain fade instead of the scale.
struct CelebrationView: View {
    let content: CelebrationContent
    var autoClose: Duration? = .seconds(2.5)
    let onClose: () -> Void
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 48
    @State private var shown = false

    private var reduceMotion: Bool { systemReduceMotion || MotionOverride.reduce }

    var body: some View {
        ZStack {
            Theme.foreground.ignoresSafeArea()
            VStack(alignment: .leading, spacing: Metrics.m) {
                Spacer()
                Text(content.label)
                    .font(Typography.label)
                    .tracking(Typography.labelTracking)
                Text(content.headline)
                    .font(.system(size: headlineSize, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
                if let detail = content.detail {
                    Text(detail).font(Typography.title)
                }
                if !content.others.isEmpty {
                    VStack(alignment: .leading, spacing: Metrics.xs) {
                        Text("TAMBÉM").font(Typography.label).tracking(Typography.labelTracking)
                        ForEach(content.others, id: \.self) { Text($0).font(Typography.body) }
                    }
                    .padding(.top, Metrics.l)
                }
                Spacer()
                Text("Toque para fechar")
                    .font(Typography.caption)
                    .opacity(0.7)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.background)
            .padding(Metrics.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .scaleEffect(shown || reduceMotion ? 1 : 0.94, anchor: .bottomLeading)
        }
        .opacity(shown ? 1 : 0)
        .contentShape(Rectangle())
        .onTapGesture(perform: onClose)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(content.spoken)
        .accessibilityHint("Toque duas vezes para fechar")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.escape, onClose)
        .accessibilityIdentifier("celebration")
        .onAppear {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.25)) { shown = true }
            UIAccessibility.post(notification: .screenChanged, argument: content.spoken)
        }
        .task {
            guard let autoClose, !UIAccessibility.isVoiceOverRunning else { return }
            try? await Task.sleep(for: autoClose)
            if !Task.isCancelled { onClose() }
        }
    }
}

extension CelebrationView {
    /// 2.5 s; DEBUG `-celebrationStays` keeps it until a tap, so UI tests can read and close it.
    static var standardAutoClose: Duration? {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-celebrationStays") { return nil }
        #endif
        return .seconds(2.5)
    }
}

/// DEBUG: `-reduceMotion` behaves as if Reduce Motion were on, for tests and screenshots.
enum MotionOverride {
    static var reduce: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-reduceMotion")
        #else
        false
        #endif
    }
}

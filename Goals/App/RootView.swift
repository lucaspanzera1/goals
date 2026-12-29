import SwiftUI

/// Temporary root screen. Replaced by the Home in stage 4.
struct RootView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("CEM")
                .font(.system(.largeTitle, design: .monospaced).weight(.bold))
            Text("Em construção")
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    RootView()
}

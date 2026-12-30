import SwiftUI

struct NFCPulseView: View {
    let isActive: Bool

    @State private var animateRings = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(
                        AppTheme.accent.opacity(isActive ? 0.38 : 0.14),
                        lineWidth: isActive ? 2 : 1.2
                    )
                    .frame(width: 84, height: 84)
                    .scaleEffect(ringScale(for: index))
                    .opacity(ringOpacity(for: index))
                    .animation(
                        isActive
                            ? .easeOut(duration: 1.8)
                                .repeatForever(autoreverses: false)
                                .delay(Double(index) * 0.45)
                            : .easeInOut(duration: 0.4),
                        value: animateRings
                    )
            }

            Circle()
                .fill(
                    RadialGradient(
                        colors: [AppTheme.accent.opacity(0.28), AppTheme.accent.opacity(0.04)],
                        center: .center,
                        startRadius: 8,
                        endRadius: 56
                    )
                )
                .frame(width: 108, height: 108)

            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 56, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isActive ? AppTheme.cyan : AppTheme.accent)
                .scaleEffect(isActive ? 1.06 : 1.0)
                .animation(.easeInOut(duration: 0.35), value: isActive)
        }
        .frame(width: 168, height: 168)
        .onAppear {
            animateRings = isActive
        }
        .onChange(of: isActive) { _, active in
            animateRings = active
        }
    }

    private func ringScale(for index: Int) -> CGFloat {
        if isActive {
            return animateRings ? 2.05 : 1.0
        }
        return 1.12 + CGFloat(index) * 0.22
    }

    private func ringOpacity(for index: Int) -> Double {
        if isActive {
            return animateRings ? 0.0 : 0.75
        }
        return 0.45 - Double(index) * 0.13
    }
}

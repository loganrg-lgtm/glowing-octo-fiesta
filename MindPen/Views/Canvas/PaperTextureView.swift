import SwiftUI

struct PaperTextureView: View {
    var body: some View {
        ZStack {
            // Base warm paper color
            Constants.Colors.paperBackground

            // Subtle ruling lines
            RulingLinesView()
                .opacity(0.15)

            // Very subtle grain texture overlay
            Canvas { context, size in
                // Simulate paper grain with tiny dots
                var rng = SystemRandomNumberGenerator()
                let dotCount = Int(size.width * size.height / 400)
                for _ in 0..<dotCount {
                    let x = CGFloat.random(in: 0...size.width, using: &rng)
                    let y = CGFloat.random(in: 0...size.height, using: &rng)
                    let opacity = Double.random(in: 0.01...0.04, using: &rng)
                    let radius = CGFloat.random(in: 0.3...1.0, using: &rng)
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                        with: .color(Color.brown.opacity(opacity))
                    )
                }
            }
        }
    }
}

struct RulingLinesView: View {
    let lineSpacing: CGFloat = 32

    var body: some View {
        GeometryReader { geometry in
            Path { path in
                var y = lineSpacing * 3  // Start below header area
                while y < geometry.size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                    y += lineSpacing
                }
            }
            .stroke(
                Color(red: 0.70, green: 0.60, blue: 0.45),
                lineWidth: 0.5
            )
        }
    }
}

// MARK: - Preview
#Preview {
    PaperTextureView()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
}

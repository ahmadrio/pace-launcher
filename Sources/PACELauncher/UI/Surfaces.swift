import SwiftUI

/// Shapes and fills for content that sits on Liquid Glass. Glass itself is
/// only for panels, bars and buttons: rows and cards on top of it use plain
/// fills, since glass cannot sample other glass.
enum Surface {
    static let panelRadius: CGFloat = 28
    /// Space between the panel's edge and what is inside it.
    static let inset: CGFloat = 10
    /// Concentric with the panel's corners.
    static let cardRadius = panelRadius - inset
    static let rowRadius: CGFloat = 14
}

/// The selected row: an accent fill, lit from above like the glass it is on.
struct SelectionHighlight: View {
    @Environment(\.colorSchemeContrast) private var contrast
    let color: Color

    private var shape: RoundedRectangle { .rect(cornerRadius: Surface.rowRadius) }

    var body: some View {
        shape
            .fill(LinearGradient(colors: [color.opacity(0.42), color.opacity(0.28)], startPoint: .top, endPoint: .bottom))
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: contrast == .increased ? [.primary] : [.white.opacity(0.35), .white.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 1
                )
            }
    }
}

/// A key name in the footer or a list ("esc", "gh").
struct Keycap: View {
    let key: String
    var design: Font.Design = .default

    var body: some View {
        Text(key)
            .font(.system(size: 11, weight: .medium, design: design))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary, in: .rect(cornerRadius: 6))
    }
}

extension View {
    /// Fades a scroll view's content out at the top and bottom instead of
    /// cutting it off at a divider. Not the system's scroll edge effect:
    /// that samples the background again, which shows as a band of another
    /// colour inside a glass panel. Content at rest is never faded.
    func fadingScrollEdges(_ length: CGFloat = 12) -> some View {
        contentMargins(.vertical, length, for: .scrollContent)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: length)
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: length)
                }
            }
    }
}

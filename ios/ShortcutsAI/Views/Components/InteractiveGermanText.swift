import SwiftUI

/// Flow layout that wraps interactive German words naturally across lines.
struct WordFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 5
    var verticalSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += lineHeight + verticalSpacing
                lineHeight = 0
            }
            x += size.width + horizontalSpacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: maxWidth.isFinite ? maxWidth : x, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + verticalSpacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + horizontalSpacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

/// Renders German text where tapping OR long-pressing any word opens its meaning & pronunciation sheet.
struct InteractiveGermanText: View {
    let text: String
    var font: Font = .subheadline
    var textColor: Color = .white
    var onSelectWord: (String) -> Void

    private var tokens: [String] {
        text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
    }

    var body: some View {
        WordFlowLayout(horizontalSpacing: 5, verticalSpacing: 4) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                let clean = token.trimmingCharacters(in: CharacterSet.punctuationCharacters)
                Text(token)
                    .font(font)
                    .foregroundStyle(textColor)
                    .padding(.vertical, 1)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard !clean.isEmpty else { return }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onSelectWord(clean)
                    }
                    .onLongPressGesture(minimumDuration: 0.25) {
                        guard !clean.isEmpty else { return }
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onSelectWord(clean)
                    }
            }
        }
    }
}

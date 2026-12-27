//
//  BalancedText.swift
//  Staccata
//

import SwiftUI

/// Makes a text as narrow as it can be without needing another line, so its lines are about equally long.
struct Balanced: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let text = subviews.first else { return .zero }
        guard let width = proposal.width, width.isFinite else { return text.sizeThatFits(proposal) }
        return text.sizeThatFits(ProposedViewSize(width: balancedWidth(of: text, within: width), height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: ceil(bounds.width), height: nil))
    }

    private func balancedWidth(of text: LayoutSubview, within width: CGFloat) -> CGFloat {
        let height = text.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
        // A width that is too small may break a word instead of adding a line, so it stops at the half.
        var low = width / 2, high = width
        while high - low > 2 {
            let middle = (low + high) / 2
            if text.sizeThatFits(ProposedViewSize(width: middle, height: nil)).height > height { low = middle } else { high = middle }
        }
        return ceil(high)
    }
}

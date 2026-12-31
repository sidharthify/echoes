// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftMath
import SwiftUI

// a drawn formula and how far it reaches below the line it stands on.
@MainActor
struct Formula {
    let image: Image
    let descent: CGFloat

    // a formula is drawn again with every word that's added after it, so it's worth keeping.
    private static var drawn: [String: Formula] = [:]

    // nil if it isn't valid LaTeX, which happens a lot before it's fully written.
    static func draw(_ latex: String, size: CGFloat, mode: MTMathUILabelMode) -> Formula? {
        let key = "\(mode) \(size) \(latex)"
        if let formula = drawn[key] {
            return formula
        }
        var source = MathImage(latex: latex, fontSize: size, textColor: .black, labelMode: mode)
        guard case (_, let image?, let layout?) = source.asImage() else {
            return nil
        }
        // a template takes on the color of the text around it, in dark mode too.
        let formula = Formula(
            image: Image(uiImage: image.withRenderingMode(.alwaysTemplate)),
            descent: layout.descent)
        drawn[key] = formula
        return formula
    }
}

struct FormulaBlock: View {
    let latex: String

    @ScaledMetric private var size: CGFloat = 20

    var body: some View {
        if let formula = Formula.draw(latex, size: size, mode: .display) {
            ScrollView(.horizontal) {
                formula.image
                    .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .accessibilityLabel(latex)
        } else {
            Text(latex)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

// Text can't lay out a formula, but it can hold a picture of one that stands on its baseline.
struct RichText: View {
    let text: AttributedString

    @ScaledMetric private var size: CGFloat = 18

    var body: some View {
        text.runs.reduce(Text(verbatim: "")) { whole, run in
            Text("\(whole)\(part(AttributedString(text[run.range])))")
        }
    }

    private func part(_ run: AttributedString) -> Text {
        let plain = String(run.characters)
        guard plain.hasPrefix(String.formulaMark) else {
            // the font picked for replies would win over the one code comes with.
            let isCode = run.inlinePresentationIntent?.contains(.code) == true
            return isCode ? Text(run).fontDesign(.monospaced) : Text(run)
        }
        let latex = String(plain.dropFirst())
        guard let formula = Formula.draw(latex, size: size, mode: .text) else {
            return Text(verbatim: latex)
        }
        return Text(formula.image)
            .baselineOffset(-formula.descent)
            .accessibilityLabel(latex)
    }
}

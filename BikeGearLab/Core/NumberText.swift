import Foundation

/// Number formatting that gives the same text as the reference page.
enum NumberText {
    /// Matches JavaScript's `toFixed`: exact halves round away from zero
    /// (50 ÷ 16 = 3.125 shows as 3.13), where `String(format:)` alone rounds them to even.
    static func fixed(_ value: Double, _ decimals: Int) -> String {
        let factor = pow(10, Double(decimals))
        let scaled = value * factor
        let isExactProduct = (-scaled).addingProduct(value, factor) == 0
        let isHalf = abs(scaled.truncatingRemainder(dividingBy: 1)) == 0.5
        let rounded = isExactProduct && isHalf
            ? scaled.rounded(.toNearestOrAwayFromZero) / factor
            : value
        return String(format: "%.\(decimals)f", rounded)
    }

    /// A whole-number percentage, such as "328%".
    static func wholePercent(_ value: Double) -> String {
        fixed((value + 0.5).rounded(.down), 0) + "%"
    }

    /// The shortest form of a number: "170" or "172.5".
    static func plain(_ value: Double) -> String {
        let text = "\(value)"
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }
}

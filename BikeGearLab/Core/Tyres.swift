import Foundation

struct Tyre: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    let circumferenceMm: Int

    /// Wording used in the tyre list.
    var optionLabel: String { "\(label) (\(circumferenceMm) mm)" }

    /// The size without its description, such as "700 × 28c (28-622)".
    var shortLabel: String {
        String(label.prefix { $0 != "—" }).trimmingCharacters(in: .whitespaces)
    }

    static let customID = "custom"
    static let fallbackCircumferenceMm = 2136.0

    static func withID(_ id: String) -> Tyre {
        all.first { $0.id == id } ?? all[2]
    }

    static let all: [Tyre] = [
        Tyre(id: "700x23", label: "700 × 23c (23-622) — Road Narrow", circumferenceMm: 2096),
        Tyre(id: "700x25", label: "700 × 25c (25-622) — Road Classic", circumferenceMm: 2105),
        Tyre(id: "700x28", label: "700 × 28c (28-622) — Road Modern", circumferenceMm: 2136),
        Tyre(id: "700x30", label: "700 × 30c (30-622) — Endurance Road", circumferenceMm: 2146),
        Tyre(id: "700x32", label: "700 × 32c (32-622) — All-Road", circumferenceMm: 2155),
        Tyre(id: "700x35", label: "700 × 35c (35-622) — Cyclocross / Commuter", circumferenceMm: 2168),
        Tyre(id: "700x38", label: "700 × 38c (40-622) — Gravel Light", circumferenceMm: 2180),
        Tyre(id: "700x40", label: "700 × 40c (40-622) — Gravel Standard", circumferenceMm: 2200),
        Tyre(id: "700x45", label: "700 × 45c (45-622) — Gravel Wide", circumferenceMm: 2224),
        Tyre(id: "700x50", label: "700 × 50c (50-622) — Monster Gravel", circumferenceMm: 2255),
        Tyre(id: "650x47", label: "650b × 47c (47-584) — Road Plus / Gravel", circumferenceMm: 2130),
        Tyre(id: "650x2.1", label: "27.5 × 2.10\" (54-584) — MTB / Gravel", circumferenceMm: 2148),
        Tyre(id: "27.5x2.25", label: "27.5 × 2.25\" (57-584) — MTB Trail", circumferenceMm: 2182),
        Tyre(id: "29x2.1", label: "29 × 2.10\" (54-622) — XC MTB", circumferenceMm: 2288),
        Tyre(id: "29x2.25", label: "29 × 2.25\" (57-622) — MTB Standard", circumferenceMm: 2305),
        Tyre(id: "29x2.4", label: "29 × 2.40\" (60-622) — MTB Trail/Enduro", circumferenceMm: 2326),
        Tyre(id: "26x2.0", label: "26 × 2.00\" (50-559) — Classic MTB / Touring", circumferenceMm: 2055),
        Tyre(id: "20x1.5", label: "20 × 1.50\" (40-406) — Folding / Cargo", circumferenceMm: 1520),
        Tyre(id: "16x1.35", label: "16 × 1.35\" (35-349) — Brompton", circumferenceMm: 1330),
        Tyre(id: customID, label: "Custom Wheel Circumference (mm)...", circumferenceMm: 2136),
    ]
}

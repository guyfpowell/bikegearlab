import Foundation

/// Which side of the comparison a bike is on.
enum BikeSlot: String, CaseIterable, Identifiable, Sendable {
    case a = "A"
    case b = "B"

    var id: Self { self }
    var title: String { "Bike \(rawValue)" }
}

/// A bike exactly as entered. Fields stay as text so blanks and part-typed values are kept.
struct BikeSetup: Codable, Hashable, Sendable {
    var name: String
    var chainrings: String
    var crankLength: String
    var cassette: String
    var tyreID: String
    var customCircumference: String

    static func pageDefault(for slot: BikeSlot) -> BikeSetup {
        switch slot {
        case .a:
            BikeSetup(
                name: "Road 2x (50/34 × 11-32)",
                chainrings: "50, 34",
                crankLength: "172.5",
                cassette: "11, 12, 13, 14, 15, 17, 19, 21, 24, 28, 32",
                tyreID: "700x28",
                customCircumference: "2136"
            )
        case .b:
            BikeSetup(
                name: "Gravel 1x (40T × 10-44)",
                chainrings: "40",
                crankLength: "170",
                cassette: "10, 11, 13, 15, 17, 19, 21, 24, 28, 32, 38, 44",
                tyreID: "700x45",
                customCircumference: "2224"
            )
        }
    }

    /// The entered name, or "Bike A" / "Bike B" when it is blank.
    func displayName(in slot: BikeSlot) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? slot.title : trimmed
    }

    /// Largest first.
    var rings: [Int] { Self.parseTeeth(chainrings).sorted(by: >) }

    /// Smallest first.
    var cogs: [Int] { Self.parseTeeth(cassette).sorted() }

    var crankMm: Double { Self.parseLength(crankLength) ?? 170 }

    var usesCustomCircumference: Bool { tyreID == Tyre.customID }

    var circumferenceMm: Double {
        usesCustomCircumference
            ? Self.parseLength(customCircumference) ?? Tyre.fallbackCircumferenceMm
            : Double(Tyre.withID(tyreID).circumferenceMm)
    }

    var tyreLabel: String {
        usesCustomCircumference
            ? "Custom (\(NumberText.plain(circumferenceMm)) mm)"
            : Tyre.withID(tyreID).shortLabel
    }

    /// Reads whole numbers from 8 to 75 separated by commas, spaces, semicolons, slashes or
    /// hyphens. Anything else is ignored, and so are repeats.
    static func parseTeeth(_ text: String) -> Set<Int> {
        let entries = text.split { $0.isWhitespace || ",;/-".contains($0) }
        return Set(entries.compactMap(leadingInteger).filter { (8...75).contains($0) })
    }

    /// "50T" reads as 50, as it does on the page.
    private static func leadingInteger(_ entry: Substring) -> Int? {
        let unsigned = entry.first == "+" ? entry.dropFirst() : entry
        return Int(unsigned.prefix { $0.isASCII && $0.isNumber })
    }

    /// Nil when the text is blank, zero or not a usable length. Accepts a decimal comma,
    /// because the number keyboard shows one in some regions.
    private static func parseLength(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(trimmed.replacingOccurrences(of: ",", with: ".")),
              value.isFinite, value > 0 else { return nil }
        return value
    }
}

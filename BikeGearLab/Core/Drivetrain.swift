import Foundation

/// One chainring and cog combination.
struct Gear: Identifiable, Hashable, Sendable {
    struct ID: Hashable, Sendable {
        let slot: BikeSlot
        let ring: Int
        let cog: Int
    }

    let id: ID
    let isCrossChained: Bool
    let gearRatio: Double
    let development: Double
    let gearInches: Double
    let gainRatio: Double
    let speedKmh: Double
    let speedMph: Double

    var ring: Int { id.ring }
    var cog: Int { id.cog }
    var combo: String { "\(ring)×\(cog)" }

    init(id: ID, circumferenceMm: Double, crankMm: Double, cadence: Int, isCrossChained: Bool) {
        self.id = id
        self.isCrossChained = isCrossChained
        gearRatio = Double(id.ring) / Double(id.cog)
        development = (circumferenceMm / 1000) * gearRatio
        gearInches = (circumferenceMm / .pi) / 25.4 * gearRatio
        gainRatio = (circumferenceMm / (2 * .pi)) / crankMm * gearRatio
        speedKmh = development * Double(cadence) * 60 / 1000
        speedMph = speedKmh * 0.621371
    }

    func value(_ metric: GearMetric) -> Double {
        switch metric {
        case .gearInches: gearInches
        case .development: development
        case .gainRatio: gainRatio
        case .gearRatio: gearRatio
        case .speedKmh: speedKmh
        case .speedMph: speedMph
        }
    }
}

/// Every gear on one bike, with its summary figures.
struct Drivetrain: Sendable {
    /// One chainring's gears, easiest first.
    struct Ring: Identifiable, Sendable {
        let teeth: Int
        let gears: [Gear]
        var id: Int { teeth }
    }

    static let invalidTeethMessage = "Please enter valid chainring and cog tooth counts (between 8T and 75T)."

    let slot: BikeSlot
    let name: String
    let tyreLabel: String
    let crankMm: Double
    let cogs: [Int]
    /// Largest chainring first.
    let rings: [Ring]
    let lowest: Gear
    let highest: Gear
    let rangePercent: Double
    let averageStepPercent: Double

    var gearCount: Int { rings.count * cogs.count }

    /// Nil when there is no valid chainring or no valid cog.
    init?(slot: BikeSlot, setup: BikeSetup, cadence: Int) {
        let ringTeeth = setup.rings
        let cogs = setup.cogs

        rings = ringTeeth.enumerated().map { ringIndex, ring in
            let gears = cogs.enumerated().map { cogIndex, cog in
                Gear(
                    id: Gear.ID(slot: slot, ring: ring, cog: cog),
                    circumferenceMm: setup.circumferenceMm,
                    crankMm: setup.crankMm,
                    cadence: cadence,
                    isCrossChained: Self.isCrossChained(
                        ringIndex: ringIndex, ringCount: ringTeeth.count,
                        cogIndex: cogIndex, cogCount: cogs.count
                    )
                )
            }
            return Ring(teeth: ring, gears: gears.reversed())
        }

        let sorted = rings.flatMap(\.gears).sorted { $0.gearRatio < $1.gearRatio }
        guard let lowest = sorted.first, let highest = sorted.last else { return nil }

        // Gears that are almost the same (0.2% or less apart) don't count as a step.
        let steps = zip(sorted, sorted.dropFirst())
            .map { Self.stepPercent(from: $0, to: $1) }
            .filter { $0 > 0.2 }

        self.slot = slot
        self.cogs = cogs
        self.lowest = lowest
        self.highest = highest
        name = setup.displayName(in: slot)
        tyreLabel = setup.tyreLabel
        crankMm = setup.crankMm
        rangePercent = Self.stepPercent(from: lowest, to: highest)
        averageStepPercent = steps.isEmpty ? 0 : steps.reduce(0, +) / Double(steps.count)
    }

    static func stepPercent(from lower: Gear, to higher: Gear) -> Double {
        (higher.gearRatio / lower.gearRatio - 1) * 100
    }

    func gear(_ id: Gear.ID) -> Gear? {
        rings.first { $0.teeth == id.ring }?.gears.first { $0.id == id }
    }

    /// The step up to the next gear on the same chainring. Nil for the hardest gear.
    func stepToNext(after gear: Gear) -> Double? {
        guard let gears = rings.first(where: { $0.teeth == gear.ring })?.gears,
              let index = gears.firstIndex(of: gear),
              gears.indices.contains(index + 1) else { return nil }
        return Self.stepPercent(from: gear, to: gears[index + 1])
    }

    /// Big ring with the two largest cogs, or smallest ring with the two smallest cogs,
    /// on bikes with two or more chainrings and at least eight cogs.
    private static func isCrossChained(ringIndex: Int, ringCount: Int, cogIndex: Int, cogCount: Int) -> Bool {
        guard ringCount >= 2, cogCount >= 8 else { return false }
        return (ringIndex == 0 && cogIndex >= cogCount - 2)
            || (ringIndex == ringCount - 1 && cogIndex <= 1)
    }
}

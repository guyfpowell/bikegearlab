import Foundation

/// The wording that compares two bikes.
struct Comparison {
    struct Insight: Identifiable {
        let title: String
        /// Bold passages are marked with `**`.
        let markdown: String
        var id: String { title }
    }

    let a: Drivetrain
    let b: Drivetrain

    func insights(metric: GearMetric) -> [Insight] {
        [
            Insight(title: "Climbing / Low End", markdown: climbing(metric)),
            Insight(title: "Top Speed / High End", markdown: topEnd(metric)),
            Insight(title: "Cadence Spacing", markdown: cadenceSpacing),
            Insight(title: "Total Drivetrain Span", markdown: span),
        ]
    }

    private func climbing(_ metric: GearMetric) -> String {
        let lowA = a.lowest.value(metric), lowB = b.lowest.value(metric)
        let difference = (lowB / lowA - 1) * 100
        let textA = metric.format(lowA), textB = metric.format(lowB)
        let percent = NumberText.fixed(abs(difference), 1)

        if abs(difference) < 0.5 {
            return "Identical easiest climbing gear (\(textA))."
        }
        return difference < 0
            ? "**Bike B** has a **\(percent)% easier** climbing gear (\(textB) vs \(textA))."
            : "**Bike A** has a **\(percent)% easier** climbing gear (\(textA) vs \(textB))."
    }

    private func topEnd(_ metric: GearMetric) -> String {
        let highA = a.highest.value(metric), highB = b.highest.value(metric)
        let difference = (highB / highA - 1) * 100
        let textA = metric.format(highA), textB = metric.format(highB)
        let percent = NumberText.fixed(abs(difference), 1)

        if abs(difference) < 0.5 {
            return "Identical top-end gear (\(textA))."
        }
        return difference > 0
            ? "**Bike B** has a **\(percent)% taller** top gear (\(textB) vs \(textA))."
            : "**Bike A** has a **\(percent)% taller** top gear (\(textA) vs \(textB))."
    }

    private var cadenceSpacing: String {
        let stepA = NumberText.fixed(a.averageStepPercent, 1)
        let stepB = NumberText.fixed(b.averageStepPercent, 1)
        return a.averageStepPercent < b.averageStepPercent
            ? "**Bike A** offers tighter cadence jumps (**\(stepA)%** vs \(stepB)% avg step)."
            : "**Bike B** offers tighter cadence jumps (**\(stepB)%** vs \(stepA)% avg step)."
    }

    private var span: String {
        "Bike A spans **\(NumberText.wholePercent(a.rangePercent))** total range (\(a.gearCount) combos) "
            + "vs Bike B's **\(NumberText.wholePercent(b.rangePercent))** (\(b.gearCount) combos)."
    }

    /// The text that Copy Comparison puts on the clipboard.
    func summaryText(cadence: Int) -> String {
        ([
            "BikeGear Lab Comparison (@ \(cadence) RPM)",
            "--------------------------------------------------",
        ] + summaryLines(a) + [""] + summaryLines(b)).joined(separator: "\n")
    }

    private func summaryLines(_ bike: Drivetrain) -> [String] {
        let rings = bike.rings.map { String($0.teeth) }.joined(separator: "/")
        let cogs = bike.cogs.map(String.init).joined(separator: "-")
        return [
            "\(bike.slot.title): \(bike.name) | Tyre: \(bike.tyreLabel) | Crank: \(NumberText.plain(bike.crankMm))mm",
            "  Rings: \(rings)T | Cogs: \(cogs)T",
            "  Lowest: \(gearText(bike.lowest)) | Highest: \(gearText(bike.highest)) | Range: \(NumberText.wholePercent(bike.rangePercent))",
        ]
    }

    private func gearText(_ gear: Gear) -> String {
        "\(NumberText.fixed(gear.gearInches, 1))\" (\(NumberText.fixed(gear.development, 2))m)"
    }
}

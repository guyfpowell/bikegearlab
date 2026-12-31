import SwiftUI

/// Every gear on one bike, grouped by chainring from easiest to hardest.
struct GearTableSection: View {
    let slot: BikeSlot
    let name: String
    let drivetrain: Drivetrain?
    let cadence: Int
    let flagsCrossChaining: Bool
    @Binding var isOpen: Bool

    var body: some View {
        Section {
            DisclosureGroup(isExpanded: $isOpen) {
                if let drivetrain {
                    ScrollView(.horizontal) {
                        table(drivetrain)
                            .padding(.vertical, 4)
                    }
                }
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(slot.title): \(name)")
                        .font(.headline)
                        .foregroundStyle(slot.color)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    if let drivetrain {
                        Text("\(drivetrain.gearCount) combinations")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func table(_ drivetrain: Drivetrain) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 7) {
            GridRow {
                Text("Combo")
                Text("Ratio")
                Text("Gear In.")
                Text("Dev. (m)")
                Text("Gain")
                Text("\(cadence) RPM")
                Text("Step")
            }
            .font(.caption.bold())
            .foregroundStyle(.secondary)

            ForEach(drivetrain.rings) { ring in
                ForEach(Array(ring.gears.enumerated()), id: \.element.id) { index, gear in
                    Divider()
                        .gridCellUnsizedAxes(.horizontal)
                    row(gear, previous: index > 0 ? ring.gears[index - 1] : nil)
                }
            }
        }
        .font(.footnote.monospacedDigit())
        .fixedSize()
    }

    private func row(_ gear: Gear, previous: Gear?) -> some View {
        GridRow {
            HStack(spacing: 4) {
                Text(gear.combo).bold()
                if flagsCrossChaining && gear.isCrossChained {
                    Text("Cross")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color(.warningText))
                        .padding(.horizontal, 5)
                        .background(Color(.warningBackground), in: .rect(cornerRadius: 4))
                        .accessibilityLabel("Cross-chain combination")
                }
            }
            Text(NumberText.fixed(gear.gearRatio, 2))
            Text(NumberText.fixed(gear.gearInches, 1) + "\"")
            Text(NumberText.fixed(gear.development, 2) + "m")
            Text(NumberText.fixed(gear.gainRatio, 2))
            Text(NumberText.fixed(gear.speedKmh, 1) + " km/h")
            Text(previous.map { "+" + NumberText.fixed(Drivetrain.stepPercent(from: $0, to: gear), 1) + "%" } ?? "—")
        }
    }
}

import SwiftUI

struct ChartScreen: View {
    @Bindable var model: ComparisonModel

    @Environment(\.dismiss) private var dismiss
    @State private var selectedGearID: Gear.ID?

    var body: some View {
        let bikes = [model.drivetrainA, model.drivetrainB].compactMap(\.self)

        NavigationStack {
            Group {
                if bikes.isEmpty {
                    Text("Enter valid gearing configurations above to visualize.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        GearChart(
                            bikes: bikes,
                            metric: model.metric,
                            showsToothLabels: model.showsToothLabels,
                            flagsCrossChaining: model.flagsCrossChaining,
                            connectsRingSteps: model.connectsRingSteps,
                            selectedGearID: $selectedGearID
                        )
                        Divider()
                        panel(bikes)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .principal) {
                    MetricPicker(metric: $model.metric)
                        .labelsHidden()
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu("Chart Options", systemImage: "slider.horizontal.3") {
                        Toggle("Show Tooth Labels", isOn: $model.showsToothLabels)
                        Toggle("Flag Cross-Chaining", isOn: $model.flagsCrossChaining)
                        Toggle("Connect Ring Steps", isOn: $model.connectsRingSteps)
                    }
                }
            }
        }
        // The panel and chart share one screen, so the very largest text sizes are capped here.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    /// The key, replaced by the selected gear's details. Both are always laid out, so the
    /// chart doesn't move when a gear is selected.
    private func panel(_ bikes: [Drivetrain]) -> some View {
        let selected = selectedGearID.flatMap { id in
            bikes.lazy.compactMap { bike in bike.gear(id).map { (bike, $0) } }.first
        }
        let (bike, gear) = selected ?? (bikes[0], bikes[0].highest)

        return ZStack(alignment: .topLeading) {
            ChartKey(bikes: bikes, metric: model.metric, flagsCrossChaining: model.flagsCrossChaining)
                .opacity(selected == nil ? 1 : 0)
                .accessibilityHidden(selected != nil)
            GearDetails(gear: gear, stepToNext: bike.stepToNext(after: gear), cadence: model.cadence)
                .opacity(selected == nil ? 0 : 1)
                .accessibilityHidden(selected == nil)
        }
        .font(.footnote)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

private struct ChartKey: View {
    let bikes: [Drivetrain]
    let metric: GearMetric
    let flagsCrossChaining: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(bikes, id: \.slot) { bike in
                HStack(spacing: 6) {
                    Circle()
                        .fill(bike.slot.color)
                        .frame(width: 10, height: 10)
                    Text("**\(bike.slot.title):** \(bike.name) (\(bike.tyreLabel))")
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            if flagsCrossChaining {
                HStack(spacing: 6) {
                    CrossChainRing()
                        .frame(width: 10, height: 10)
                    Text("Cross-chain warning (extreme angle)")
                }
            }
            Text("\(metric.name) (\(metric.explanation))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text("Tap any gear dot for details.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct GearDetails: View {
    let gear: Gear
    let stepToNext: Double?
    let cadence: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("\(gear.id.slot.title): \(gear.combo)T")
                    .foregroundStyle(gear.id.slot.color)
                Spacer()
                Text(GearMetric.gearRatio.format(gear.gearRatio))
            }
            .font(.headline)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 5) {
                GridRow {
                    detail("Gear Inches:", GearMetric.gearInches.format(gear.gearInches))
                    detail("Development:", GearMetric.development.format(gear.development))
                }
                GridRow {
                    detail("Gain Ratio:", GearMetric.gainRatio.format(gear.gainRatio))
                    if let stepToNext {
                        detail("Step to next gear:", "+\(NumberText.fixed(stepToNext, 1))%")
                    }
                }
            }

            detail(
                "Speed @ \(cadence) RPM:",
                "\(GearMetric.speedKmh.format(gear.speedKmh)) (\(GearMetric.speedMph.format(gear.speedMph)))"
            )

            Text("⚠ Extreme chainline (cross-chaining)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color(.warningText))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color(.warningBackground), in: .rect(cornerRadius: 4))
                .opacity(gear.isCrossChained ? 1 : 0)
                .accessibilityHidden(!gear.isCrossChained)
        }
    }

    private func detail(_ label: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

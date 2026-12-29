import SwiftUI
import UIKit

struct MainView: View {
    @Bindable var model: ComparisonModel

    @Environment(\.colorScheme) private var colorScheme
    @FocusState private var focusedField: BikeField?
    @State private var message: String?
    @State private var showsChart = false

    var body: some View {
        let drivetrainA = model.drivetrainA
        let drivetrainB = model.drivetrainB
        let comparison = drivetrainA.flatMap { a in drivetrainB.map { b in Comparison(a: a, b: b) } }

        NavigationStack {
            Form {
                actions(comparison)
                measurement

                Section {
                    Button("Visual gear comparison", systemImage: "chart.dots.scatter") {
                        focusedField = nil
                        showsChart = true
                    }
                }

                BikeSection(
                    slot: .a, setup: $model.bikeA, drivetrain: drivetrainA,
                    metric: model.metric, theme: model.theme, focusedField: $focusedField
                )
                BikeSection(
                    slot: .b, setup: $model.bikeB, drivetrain: drivetrainB,
                    metric: model.metric, theme: model.theme, focusedField: $focusedField
                )

                if let comparison {
                    insights(comparison)
                }

                GearTableSection(
                    slot: .a, name: model.bikeA.displayName(in: .a), drivetrain: drivetrainA,
                    cadence: model.cadence, flagsCrossChaining: model.flagsCrossChaining
                )
                GearTableSection(
                    slot: .b, name: model.bikeB.displayName(in: .b), drivetrain: drivetrainB,
                    cadence: model.cadence, flagsCrossChaining: model.flagsCrossChaining
                )
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("BikeGear Lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
        .fullScreenCover(isPresented: $showsChart) {
            ChartScreen(model: model)
                .preferredColorScheme(model.theme?.colorScheme)
        }
    }

    private func actions(_ comparison: Comparison?) -> some View {
        Section {
            Button("Swap A ↔ B", systemImage: "arrow.up.arrow.down") {
                model.swapBikes()
                message = "Swapped Bike A and Bike B setups"
            }
            Button("Copy Comparison", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = comparison?.summaryText(cadence: model.cadence)
                message = "Comparison summary copied to clipboard!"
            }
            .disabled(comparison == nil)
            Button("Theme", systemImage: "moon") {
                model.theme = colorScheme == .dark ? .light : .dark
            }
        } header: {
            Text("Side-by-Side Drivetrain & Shared-Scale Gearing Comparator")
                .textCase(nil)
        } footer: {
            TransientMessage(text: $message)
        }
    }

    private var measurement: some View {
        Section {
            MetricPicker(metric: $model.metric)
            VStack(alignment: .leading) {
                LabeledContent("Cadence:", value: "\(model.cadence) RPM")
                    .monospacedDigit()
                Slider(value: cadence, in: 50...130) {
                    Text("Cadence:")
                }
                .accessibilityValue("\(model.cadence) RPM")
            }
        }
    }

    /// Whole numbers only. The slider's own step option would draw 81 tick marks.
    private var cadence: Binding<Double> {
        Binding {
            Double(model.cadence)
        } set: {
            model.cadence = Int($0.rounded())
        }
    }

    private func insights(_ comparison: Comparison) -> some View {
        Section {
            ForEach(comparison.insights(metric: model.metric)) { insight in
                VStack(alignment: .leading, spacing: 4) {
                    Text(insight.title)
                        .font(.caption.bold())
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                    Text((try? AttributedString(markdown: insight.markdown)) ?? AttributedString(insight.markdown))
                        .font(.subheadline)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The metric choice, shared by the main screen and the chart.
struct MetricPicker: View {
    @Binding var metric: GearMetric

    var body: some View {
        Picker("Gearing Metric", selection: $metric) {
            ForEach(GearMetric.allCases) { metric in
                Text(metric.optionLabel).tag(metric)
            }
        }
        .pickerStyle(.menu)
    }
}

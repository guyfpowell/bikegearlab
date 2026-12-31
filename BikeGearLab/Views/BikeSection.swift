import SwiftData
import SwiftUI

/// Identifies a text field on the main screen.
struct BikeField: Hashable {
    enum Kind {
        case name, chainrings, crankLength, cassette, customCircumference
    }

    let slot: BikeSlot
    let kind: Kind
}

struct BikeSection: View {
    let slot: BikeSlot
    @Binding var setup: BikeSetup
    let drivetrain: Drivetrain?
    let metric: GearMetric
    @Binding var isOpen: Bool
    var focusedField: FocusState<BikeField?>.Binding

    @Environment(\.modelContext) private var modelContext
    @Query private var savedBikes: [SavedBike]
    @State private var showsSavedBikes = false
    @State private var showsSaveAlert = false
    @State private var saveAlert: SaveAlert?
    @State private var message: String?

    private enum SaveAlert {
        case replace(BikeSetup)
        case listFull
        case failed

        var title: String {
            switch self {
            case .replace: "Replace Saved Bike?"
            case .listFull, .failed: "Bike Not Saved"
            }
        }

        var message: String {
            switch self {
            case .replace(let setup): "A bike named “\(setup.name)” is already saved. Do you want to replace it?"
            case .listFull: "My garage is full. Delete a bike first."
            case .failed: "The bike could not be saved. Please try again."
            }
        }
    }

    var body: some View {
        Section {
            DisclosureGroup(isExpanded: expansion) {
                field("\(slot.title) Name", text: $setup.name, kind: .name)
                    .font(.headline)

                presetPicker("Front Chainrings (T)", none: "Presets...", presets: TeethPreset.chainrings, teeth: $setup.chainrings)
                field(
                    "Front Chainrings (T)", prompt: slot == .a ? "e.g. 50, 34" : "e.g. 46, 30",
                    text: $setup.chainrings, kind: .chainrings
                )
                .keyboardType(.numbersAndPunctuation)

                LabeledContent("Crank Length (mm)") {
                    field("Crank Length (mm)", text: $setup.crankLength, kind: .crankLength)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }

                presetPicker("Rear Cassette Cogs (T)", none: "Cassette Presets...", presets: TeethPreset.cassettes, teeth: $setup.cassette)
                field(
                    "Rear Cassette Cogs (T)",
                    prompt: slot == .a
                        ? "e.g. 11, 12, 13, 15, 17, 19, 21, 24, 28, 32"
                        : "e.g. 10, 11, 13, 15, 17, 19, 21, 24, 28, 32, 38, 44",
                    text: $setup.cassette, kind: .cassette
                )
                .keyboardType(.numbersAndPunctuation)
                .font(.subheadline)

                tyre

                if drivetrain == nil {
                    Text(Drivetrain.invalidTeethMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                summary
                saveButtons
            } label: {
                Text(setup.displayName(in: slot))
                    .font(.headline)
            }
        } header: {
            Text(slot.title)
                .font(.headline)
                .foregroundStyle(slot.color)
                .textCase(nil)
        }
        .tint(slot.color)
    }

    /// Ignores attempts to collapse the card while it shows the invalid teeth error.
    private var expansion: Binding<Bool> {
        Binding {
            isOpen
        } set: { open in
            guard open || drivetrain != nil else { return }
            if !open {
                focusedField.wrappedValue = nil
                message = nil
            }
            isOpen = open
        }
    }

    // MARK: Fields

    private func field(_ label: String, prompt: String = "", text: Binding<String>, kind: BikeField.Kind) -> some View {
        TextField(label, text: text, prompt: Text(prompt))
            .focused(focusedField, equals: BikeField(slot: slot, kind: kind))
            .autocorrectionDisabled()
            .submitLabel(.done)
            .accessibilityLabel(label)
    }

    /// Shows the preset that matches the teeth entered, if there is one.
    private func presetPicker(_ label: String, none: String, presets: [TeethPreset], teeth: Binding<String>) -> some View {
        let selection = Binding<TeethPreset?> {
            let entered = BikeSetup.parseTeeth(teeth.wrappedValue)
            return presets.first { BikeSetup.parseTeeth($0.teeth) == entered }
        } set: { preset in
            if let preset { teeth.wrappedValue = preset.teeth }
        }

        return Picker(label, selection: selection) {
            Text(none).tag(TeethPreset?.none)
            ForEach(presets) { preset in
                Text(preset.label).tag(TeethPreset?.some(preset))
            }
        }
        .listRowSeparator(.hidden, edges: .bottom)
    }

    @ViewBuilder
    private var tyre: some View {
        Picker("Wheel & Tyre Size", selection: $setup.tyreID) {
            ForEach(Tyre.all) { tyre in
                Text(tyre.optionLabel).tag(tyre.id)
            }
        }
        .pickerStyle(.navigationLink)

        if setup.usesCustomCircumference {
            field(
                "Circumference in mm",
                prompt: "Circumference in mm (e.g. \(slot == .a ? "2136" : "2224"))",
                text: $setup.customCircumference, kind: .customCircumference
            )
            .keyboardType(.decimalPad)
        }
    }

    private var summary: some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
            GridRow {
                figure("Lowest", drivetrain.map { metric.format($0.lowest.value(metric)) })
                figure("Highest", drivetrain.map { metric.format($0.highest.value(metric)) })
            }
            GridRow {
                figure("Range", drivetrain.map { NumberText.wholePercent($0.rangePercent) })
                figure("Avg Step", drivetrain.map { NumberText.fixed($0.averageStepPercent, 1) + "%" })
            }
        }
    }

    private func figure(_ label: String, _ value: String?) -> some View {
        VStack(alignment: .leading) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value ?? "—")
                .font(.title3.bold().monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Saving

    private var saveButtons: some View {
        HStack {
            Button("Save", action: save)
                .disabled(drivetrain == nil)
            Button("My garage") { showsSavedBikes = true }
            Spacer()
            TransientMessage(text: $message)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.bordered)
        .alert(saveAlert?.title ?? "", isPresented: $showsSaveAlert, presenting: saveAlert) { alert in
            if case .replace(let setup) = alert {
                Button("Replace", role: .destructive) { replace(with: setup) }
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: { alert in
            Text(alert.message)
        }
        .sheet(isPresented: $showsSavedBikes) {
            SavedBikesView { setup = $0 }
        }
    }

    private func save() {
        var named = setup
        named.name = setup.displayName(in: slot)

        if savedBikes.contains(where: { $0.name == named.name }) {
            present(.replace(named))
        } else if savedBikes.count >= SavedBike.limit {
            present(.listFull)
        } else {
            modelContext.insert(SavedBike(named))
            commit()
        }
    }

    private func replace(with setup: BikeSetup) {
        savedBikes.first { $0.name == setup.name }?.replaceSetup(with: setup)
        commit()
    }

    private func commit() {
        do {
            try modelContext.save()
            message = "Saved"
        } catch {
            modelContext.rollback()
            present(.failed)
        }
    }

    private func present(_ alert: SaveAlert) {
        saveAlert = alert
        showsSaveAlert = true
    }
}

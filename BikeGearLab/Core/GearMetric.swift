import Foundation

/// The six ways a gear can be measured.
enum GearMetric: String, CaseIterable, Identifiable, Sendable {
    case gearInches
    case development
    case gainRatio
    case gearRatio
    case speedKmh
    case speedMph

    var id: Self { self }

    /// Wording used where the metric is chosen.
    var optionLabel: String {
        self == .development ? "Development (m)" : name
    }

    var name: String {
        switch self {
        case .gearInches: "Gear Inches"
        case .development: "Development"
        case .gainRatio: "Gain Ratio"
        case .gearRatio: "Gear Ratio"
        case .speedKmh: "Speed (km/h)"
        case .speedMph: "Speed (mph)"
        }
    }

    var unit: String {
        switch self {
        case .gearInches: "\""
        case .development: " m"
        case .gainRatio: ""
        case .gearRatio: "×"
        case .speedKmh: " km/h"
        case .speedMph: " mph"
        }
    }

    var decimals: Int {
        switch self {
        case .gearInches, .speedKmh, .speedMph: 1
        case .development, .gainRatio, .gearRatio: 2
        }
    }

    var explanation: String {
        switch self {
        case .gearInches: "Equivalent drive-wheel diameter in inches (Wheel Diameter″ × Front / Rear)"
        case .development: "Distance traveled per single pedal revolution in meters"
        case .gainRatio: "Sheldon Brown's crank-length-compensated mechanical leverage (Wheel Radius / Crank × Front / Rear)"
        case .gearRatio: "Pure tooth ratio (Front Teeth ÷ Rear Teeth)"
        case .speedKmh: "Cruising speed at selected cadence"
        case .speedMph: "Cruising speed in miles per hour at selected cadence"
        }
    }

    func format(_ value: Double) -> String {
        NumberText.fixed(value, decimals) + unit
    }
}

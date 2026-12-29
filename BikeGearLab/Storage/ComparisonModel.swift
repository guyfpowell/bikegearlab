import Foundation
import Observation

/// Everything on the main screen. Bike A, Bike B and the chosen theme are kept between launches.
@MainActor
@Observable
final class ComparisonModel {
    enum Theme: String {
        case light, dark
    }

    var bikeA: BikeSetup { didSet { store(bikeA, for: .a) } }
    var bikeB: BikeSetup { didSet { store(bikeB, for: .b) } }

    /// Nil until Theme is used, so the app follows the phone.
    var theme: Theme? { didSet { defaults.set(theme?.rawValue, forKey: Self.themeKey) } }

    var metric = GearMetric.gearInches
    var cadence = 90
    var showsToothLabels = true
    var flagsCrossChaining = true
    var connectsRingSteps = true

    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let themeKey = "theme"

    init() {
        bikeA = Self.storedBike(for: .a) ?? .pageDefault(for: .a)
        bikeB = Self.storedBike(for: .b) ?? .pageDefault(for: .b)
        theme = UserDefaults.standard.string(forKey: Self.themeKey).flatMap(Theme.init)
    }

    var drivetrainA: Drivetrain? { Drivetrain(slot: .a, setup: bikeA, cadence: cadence) }
    var drivetrainB: Drivetrain? { Drivetrain(slot: .b, setup: bikeB, cadence: cadence) }

    func swapBikes() {
        (bikeA, bikeB) = (bikeB, bikeA)
    }

    private static func key(for slot: BikeSlot) -> String { "currentBike\(slot.rawValue)" }

    private static func storedBike(for slot: BikeSlot) -> BikeSetup? {
        UserDefaults.standard.data(forKey: key(for: slot))
            .flatMap { try? JSONDecoder().decode(BikeSetup.self, from: $0) }
    }

    private func store(_ setup: BikeSetup, for slot: BikeSlot) {
        defaults.set(try? JSONEncoder().encode(setup), forKey: Self.key(for: slot))
    }
}

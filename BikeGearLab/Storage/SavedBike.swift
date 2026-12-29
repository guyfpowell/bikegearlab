import Foundation
import SwiftData

/// A bike in the saved list.
@Model
final class SavedBike {
    static let limit = 10

    var name: String
    var chainrings: String
    var crankLength: String
    var cassette: String
    var tyreID: String
    var customCircumference: String

    init(_ setup: BikeSetup) {
        name = setup.name
        chainrings = setup.chainrings
        crankLength = setup.crankLength
        cassette = setup.cassette
        tyreID = setup.tyreID
        customCircumference = setup.customCircumference
    }

    var setup: BikeSetup {
        BikeSetup(
            name: name,
            chainrings: chainrings,
            crankLength: crankLength,
            cassette: cassette,
            tyreID: tyreID,
            customCircumference: customCircumference
        )
    }

    /// Overwrites everything except the name, which already matches.
    func replaceSetup(with setup: BikeSetup) {
        chainrings = setup.chainrings
        crankLength = setup.crankLength
        cassette = setup.cassette
        tyreID = setup.tyreID
        customCircumference = setup.customCircumference
    }
}

import SwiftData
import SwiftUI

@main
struct BikeGearLabApp: App {
    @State private var model = ComparisonModel()
    private let container: ModelContainer

    init() {
        do {
            // Saved bikes stay on this phone, so iCloud sync is off.
            container = try ModelContainer(
                for: SavedBike.self,
                configurations: ModelConfiguration(cloudKitDatabase: .none)
            )
        } catch {
            fatalError("Could not open the saved bikes: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            MainView(model: model)
                .preferredColorScheme(model.theme?.colorScheme)
        }
        .modelContainer(container)
    }
}

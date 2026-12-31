import SwiftData
import SwiftUI

struct SavedBikesView: View {
    let onSelect: (BikeSetup) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\SavedBike.name, comparator: .localizedStandard)])
    private var savedBikes: [SavedBike]
    @State private var showsDeleteFailure = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(savedBikes) { bike in
                    Button(bike.name) {
                        onSelect(bike.setup)
                        dismiss()
                    }
                    .foregroundStyle(.primary)
                }
                .onDelete(perform: delete)
            }
            .overlay {
                if savedBikes.isEmpty {
                    ContentUnavailableView("My garage is empty.", systemImage: "bicycle")
                }
            }
            .navigationTitle("My garage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .alert("Bike Not Deleted", isPresented: $showsDeleteFailure) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The bike could not be deleted. Please try again.")
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for bike in offsets.map({ savedBikes[$0] }) {
            modelContext.delete(bike)
        }
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            showsDeleteFailure = true
        }
    }
}

import SwiftUI
import MapKit

struct FinderPanel: View {
    @ObservedObject var pilot: Pilot
    @Environment(\.dismiss) var dismiss
    @State private var query = ""
    @State private var matches: [Place] = []
    @State private var hint = ""
    @FocusState private var focused: Bool
    var body: some View {
        NavigationStack {
            List {
                TextField("Place or latitude, longitude",text:$query)
                    .focused($focused).submitLabel(.search)
                    .onSubmit { if let p = Place.parse(query) { choose(p) } }
                Section(query.isEmpty ? "Favorites" : "Results") {
                    ForEach(query.isEmpty ? pilot.saved : matches) { p in
                        Button { choose(p) } label: {
                            VStack(alignment:.leading,spacing:4) {
                                Text(p.name).foregroundStyle(.primary)
                                Text(p.label).font(.caption.monospaced()).foregroundStyle(.secondary)
                            }
                        }.buttonStyle(.plain)
                    }
                    if query.isEmpty && pilot.saved.isEmpty { Text("Star a pin to save it here.").foregroundStyle(.secondary) }
                    if !query.isEmpty && !hint.isEmpty { Text(hint).foregroundStyle(.secondary) }
                }
            }.navigationTitle("Find a place").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done"){ dismiss() } }
                .onAppear { focused = true }
                .task(id:query) { await lookup(query) }
        }
    }
    func choose(_ p: Place) {
        pilot.focus(p)
        dismiss()
    }
    func lookup(_ text: String) async {
        matches = []
        hint = ""
        guard !text.isEmpty else { return }
        if let point = Place.parse(text) { matches = [point]; return }
        hint = "Searching…"
        do {
            try await Task.sleep(for:.milliseconds(350))
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = text
            let result = try await MKLocalSearch(request:request).start()
            guard !Task.isCancelled else { return }
            matches = result.mapItems.map { item in
                Place([item.name,item.address?.shortAddress].compactMap{$0}.joined(separator:" · "),item.location.coordinate)
            }
            hint = matches.isEmpty ? "Try a different place." : ""
        } catch { if !Task.isCancelled { hint = "No result. You can also paste coordinates." } }
    }
}

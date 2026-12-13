import MapKit

/// Autocomplete for the search bar, backed by MKLocalSearchCompleter.
/// The completer calls its delegate on the main thread.
final class SearchCompleter: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var query: String = "" {
        didSet { if query != oldValue { refresh() } }
    }
    @Published private(set) var completions: [MKLocalSearchCompletion] = []
    @Published private(set) var isLoading = false

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest, .query]
    }

    /// Biases suggestions towards what is on screen.
    func bias(to region: MKCoordinateRegion?) {
        if let region { completer.region = region }
    }

    /// Text that parses as a coordinate gets its own "Go to" row instead of suggestions.
    var parsedCoordinate: GeoCoordinate? { CoordinateParser.parse(query) }

    func clear() {
        query = ""
        completions = []
    }

    private func refresh() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || CoordinateParser.parse(trimmed) != nil {
            completer.cancel()
            completions = []
            isLoading = false
        } else {
            isLoading = true
            completer.queryFragment = trimmed
        }
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        completions = Array(completer.results.prefix(15))
        isLoading = false
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        completions = []
        isLoading = false
    }
}

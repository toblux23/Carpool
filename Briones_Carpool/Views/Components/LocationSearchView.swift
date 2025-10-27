import SwiftUI
import MapKit

struct LocationSearchView: View {
    @Binding var selectedLocation: String
    @Binding var selectedCoordinate: CLLocationCoordinate2D?
    @Environment(\.dismiss) var dismiss
    
    @State private var searchText = ""
    @State private var searchResults: [LocationSearchResult] = []
    @State private var isSearching = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    
                    TextField("Search location...", text: $searchText)
                        .font(.system(size: 16))
                        .onChange(of: searchText) { newValue in
                            if !newValue.isEmpty {
                                searchLocations(query: newValue)
                            } else {
                                searchResults = []
                            }
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                            searchResults = []
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(14)
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding()
                
                // Search Results
                if isSearching {
                    ProgressView()
                        .padding()
                } else if searchResults.isEmpty && !searchText.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No locations found")
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else {
                    List(searchResults) { result in
                        Button(action: {
                            selectLocation(result)
                        }) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(result.name)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.primary)
                                
                                Text(result.address)
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    .listStyle(.plain)
                }
                
                Spacer()
            }
            .navigationTitle("Search Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    func searchLocations(query: String) {
        isSearching = true
        
        Task {
            do {
                let mapItems = try await GeocodingService.shared.searchLocations(query: query)
                
                await MainActor.run {
                    searchResults = mapItems.map { LocationSearchResult(mapItem: $0) }
                    isSearching = false
                }
            } catch {
                await MainActor.run {
                    print("❌ Search error: \(error)")
                    isSearching = false
                }
            }
        }
    }
    
    func selectLocation(_ result: LocationSearchResult) {
        selectedLocation = result.name
        selectedCoordinate = result.coordinate
        dismiss()
    }
}

// MARK: - Preview
#Preview {
    LocationSearchView(
        selectedLocation: .constant(""),
        selectedCoordinate: .constant(nil)
    )
}

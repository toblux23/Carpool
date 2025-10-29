import SwiftUI
import MapKit

struct RideMapView: View {
    let fromCoordinate: CLLocationCoordinate2D
    let toCoordinate: CLLocationCoordinate2D
    let fromName: String
    let toName: String
    
    @State private var region: MKCoordinateRegion
    @State private var route: RouteInfo?
    @State private var isLoadingRoute = true
    
    init(fromCoordinate: CLLocationCoordinate2D, toCoordinate: CLLocationCoordinate2D, fromName: String, toName: String) {
        self.fromCoordinate = fromCoordinate
        self.toCoordinate = toCoordinate
        self.fromName = fromName
        self.toName = toName
        
        // Calculate center point and span
        let centerLat = (fromCoordinate.latitude + toCoordinate.latitude) / 2
        let centerLon = (fromCoordinate.longitude + toCoordinate.longitude) / 2
        
        let latDelta = abs(fromCoordinate.latitude - toCoordinate.latitude) * 1.5
        let lonDelta = abs(fromCoordinate.longitude - toCoordinate.longitude) * 1.5
        
        _region = State(initialValue: MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
            span: MKCoordinateSpan(latitudeDelta: max(latDelta, 0.05), longitudeDelta: max(lonDelta, 0.05))
        ))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Map
            Map(coordinateRegion: $region, annotationItems: mapLocations) { location in
                MapAnnotation(coordinate: location.coordinate) {
                    VStack(spacing: 4) {
                        Image(systemName: location.icon)
                            .font(.system(size: 24))
                            .foregroundColor(.white)
                            .padding(8)
                            .background(location.color)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                        
                        Text(location.title)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white)
                            .cornerRadius(8)
                            .shadow(radius: 2)
                    }
                }
            }
            .frame(height: 300)
            .cornerRadius(12)
            
            // Route Info
            if let route = route {
                HStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Image(systemName: "road.lanes")
                            .font(.system(size: 20))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(String(format: "%.1f km", route.distanceInKm))
                            .font(.system(size: 16, weight: .semibold))
                        Text("Distance")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Divider()
                        .frame(height: 40)
                    
                    VStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 20))
                            .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                        Text(route.durationFormatted)
                            .font(.system(size: 16, weight: .semibold))
                        Text("Duration")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.top, 12)
            } else if isLoadingRoute {
                HStack {
                    ProgressView()
                    Text("Calculating route...")
                        .foregroundColor(.secondary)
                }
                .padding()
            }
        }
        .onAppear {
            calculateRoute()
        }
    }
    
    var mapLocations: [MapLocation] {
        [
            MapLocation(
                coordinate: fromCoordinate,
                title: fromName,
                icon: "circle.fill",
                color: Color.green
            ),
            MapLocation(
                coordinate: toCoordinate,
                title: toName,
                icon: "mappin.circle.fill",
                color: Color(red: 128/255, green: 0, blue: 0)
            )
        ]
    }
    
    func calculateRoute() {
        Task {
            do {
                let routeInfo = try await RouteService.shared.calculateRoute(
                    from: fromCoordinate,
                    to: toCoordinate
                )
                
                await MainActor.run {
                    route = routeInfo
                    isLoadingRoute = false
                }
            } catch {
                await MainActor.run {
                    print("❌ Route calculation error: \(error)")
                    isLoadingRoute = false
                }
            }
        }
    }
}

// MARK: - Map Location Model
struct MapLocation: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let title: String
    let icon: String
    let color: Color
}

// MARK: - Preview
#Preview {
    RideMapView(
        fromCoordinate: CLLocationCoordinate2D(latitude: 14.5995, longitude: 120.9842),
        toCoordinate: CLLocationCoordinate2D(latitude: 14.6091, longitude: 121.0223),
        fromName: "Manila",
        toName: "Quezon City"
    )
    .padding()
}

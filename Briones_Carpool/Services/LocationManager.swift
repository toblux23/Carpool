import Foundation
import CoreLocation
import MapKit

// MARK: - Location Manager
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var userLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestLocation() {
        print("📍 LocationManager: Requesting location authorization and updates")
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        print("📍 LocationManager: Got location - \(location.coordinate.latitude), \(location.coordinate.longitude)")
        DispatchQueue.main.async {
            self.userLocation = location.coordinate
        }
        manager.stopUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        print("📍 LocationManager: Authorization status changed to \(status.rawValue)")
        DispatchQueue.main.async {
            self.authorizationStatus = status
        }
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            print("📍 LocationManager: Authorization granted, starting location updates")
            manager.startUpdatingLocation()
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ LocationManager error: \(error.localizedDescription)")
    }
}

// MARK: - Geocoding Service
class GeocodingService {
    static let shared = GeocodingService()
    private let geocoder = CLGeocoder()
    
    // Convert address string to coordinates
    func geocodeAddress(_ address: String) async throws -> CLLocationCoordinate2D {
        let placemarks = try await geocoder.geocodeAddressString(address)
        
        guard let location = placemarks.first?.location else {
            throw NSError(domain: "GeocodingService", code: -1, 
                         userInfo: [NSLocalizedDescriptionKey: "Location not found"])
        }
        
        return location.coordinate
    }
    
    // Convert coordinates to address string
    func reverseGeocode(_ coordinate: CLLocationCoordinate2D) async throws -> String {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let placemarks = try await geocoder.reverseGeocodeLocation(location)
        
        guard let placemark = placemarks.first else {
            throw NSError(domain: "GeocodingService", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Address not found"])
        }
        
        var addressComponents: [String] = []
        
        if let name = placemark.name {
            addressComponents.append(name)
        }
        if let locality = placemark.locality {
            addressComponents.append(locality)
        }
        if let administrativeArea = placemark.administrativeArea {
            addressComponents.append(administrativeArea)
        }
        
        return addressComponents.joined(separator: ", ")
    }
    
    // Search for locations with autocomplete
    func searchLocations(query: String, region: MKCoordinateRegion? = nil) async throws -> [MKMapItem] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        
        if let region = region {
            request.region = region
        }
        
        let search = MKLocalSearch(request: request)
        let response = try await search.start()
        
        return response.mapItems
    }
}

// MARK: - Route Calculation Service
class RouteService {
    static let shared = RouteService()
    
    func calculateRoute(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) async throws -> RouteInfo {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: from))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: to))
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        let response = try await directions.calculate()
        
        guard let route = response.routes.first else {
            throw NSError(domain: "RouteService", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "No route found"])
        }
        
        return RouteInfo(
            distance: route.distance, // meters
            duration: route.expectedTravelTime, // seconds
            polyline: route.polyline
        )
    }
}

// MARK: - Route Info Model
struct RouteInfo {
    let distance: CLLocationDistance // in meters
    let duration: TimeInterval // in seconds
    let polyline: MKPolyline
    
    var distanceInKm: Double {
        distance / 1000.0
    }
    
    var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
}

// MARK: - Location Search Result
struct LocationSearchResult: Identifiable {
    let id = UUID()
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    
    init(mapItem: MKMapItem) {
        self.name = mapItem.name ?? "Unknown"
        self.address = mapItem.placemark.title ?? ""
        self.coordinate = mapItem.placemark.coordinate
    }
}

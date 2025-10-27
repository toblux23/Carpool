import SwiftUI
import MapKit

struct InteractiveMapView: View {
    @Binding var fromLocation: String
    @Binding var toLocation: String
    @Binding var fromCoordinate: CLLocationCoordinate2D?
    @Binding var toCoordinate: CLLocationCoordinate2D?
    @Environment(\.dismiss) var dismiss
    
    @StateObject private var locationManager = LocationManager()
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 14.5995, longitude: 120.9842), // Default, will update to user location
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var hasSetInitialLocation = false
    
    @State private var route: RouteInfo?
    @State private var isCalculatingRoute = false
    @State private var selectionMode: SelectionMode = .pickupLocation
    @State private var showingInstructions = true
    
    enum SelectionMode {
        case pickupLocation
        case destination
        case complete
        
        var instruction: String {
            switch self {
            case .pickupLocation:
                return "Tap on the map to set pickup location"
            case .destination:
                return "Tap on the map to set destination"
            case .complete:
                return "Route selected! Tap 'Confirm' to continue"
            }
        }
        
        var icon: String {
            switch self {
            case .pickupLocation:
                return "1.circle.fill"
            case .destination:
                return "2.circle.fill"
            case .complete:
                return "checkmark.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .pickupLocation:
                return .green
            case .destination:
                return .red
            case .complete:
                return .blue
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Map
                MapViewRepresentable(
                    region: $region,
                    fromCoordinate: $fromCoordinate,
                    toCoordinate: $toCoordinate,
                    onTap: handleMapTap
                )
                .ignoresSafeArea()
                
                VStack {
                    // Instruction Banner
                    if showingInstructions {
                        HStack(spacing: 12) {
                            Image(systemName: selectionMode.icon)
                                .font(.system(size: 24))
                                .foregroundColor(selectionMode.color)
                            
                            Text(selectionMode.instruction)
                                .font(.system(size: 16, weight: .medium))
                            
                            Spacer()
                            
                            Button(action: { showingInstructions = false }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                        .shadow(radius: 4)
                        .padding()
                    }
                    
                    Spacer()
                    
                    // Bottom Card
                    VStack(spacing: 16) {
                        // Location Info
                        VStack(spacing: 12) {
                            // Pickup Location
                            HStack(spacing: 12) {
                                Image(systemName: "circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Pickup Location")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(fromLocation.isEmpty ? "Not selected" : fromLocation)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(fromLocation.isEmpty ? .secondary : .primary)
                                }
                                
                                Spacer()
                                
                                if fromCoordinate != nil {
                                    Button(action: clearPickup) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                            
                            // Destination
                            HStack(spacing: 12) {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundColor(.red)
                                    .font(.system(size: 12))
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Destination")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(toLocation.isEmpty ? "Not selected" : toLocation)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(toLocation.isEmpty ? .secondary : .primary)
                                }
                                
                                Spacer()
                                
                                if toCoordinate != nil {
                                    Button(action: clearDestination) {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                        }
                        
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
                            .cornerRadius(10)
                        } else if isCalculatingRoute {
                            HStack {
                                ProgressView()
                                Text("Calculating route...")
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                        
                        // Action Buttons
                        HStack(spacing: 12) {
                            // Use Current Location
                            if fromCoordinate == nil {
                                Button(action: useCurrentLocation) {
                                    HStack {
                                        Image(systemName: "location.fill")
                                        Text("Use My Location")
                                    }
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(Color(red: 128/255, green: 0, blue: 0))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white)
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color(red: 128/255, green: 0, blue: 0), lineWidth: 1)
                                    )
                                }
                            }
                            
                            // Confirm Button
                            Button(action: confirmSelection) {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                    Text("Confirm Route")
                                }
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color(red: 128/255, green: 0, blue: 0),
                                            Color(red: 160/255, green: 0, blue: 0)
                                        ]),
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(10)
                                .shadow(color: Color(red: 128/255, green: 0, blue: 0).opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                            .disabled(fromCoordinate == nil || toCoordinate == nil)
                            .opacity(fromCoordinate == nil || toCoordinate == nil ? 0.5 : 1.0)
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20, corners: [.topLeft, .topRight])
                    .shadow(radius: 10)
                }
            }
            .navigationTitle("Select Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                print("📍 InteractiveMapView appeared - requesting location")
                locationManager.requestLocation()
            }
            .onReceive(locationManager.$userLocation) { newLocation in
                if let location = newLocation {
                    print("📍 Received location: \(location.latitude), \(location.longitude)")
                    if !hasSetInitialLocation {
                        print("📍 Centering map on user location")
                        withAnimation {
                            region.center = location
                            hasSetInitialLocation = true
                        }
                    }
                } else {
                    print("📍 No location available yet")
                }
            }
        }
    }
    
    func handleMapTap(coordinate: CLLocationCoordinate2D) {
        switch selectionMode {
        case .pickupLocation:
            fromCoordinate = coordinate
            reverseGeocode(coordinate: coordinate, isPickup: true)
            selectionMode = .destination
            showingInstructions = true
            
        case .destination:
            toCoordinate = coordinate
            reverseGeocode(coordinate: coordinate, isPickup: false)
            selectionMode = .complete
            showingInstructions = true
            calculateRoute()
            
        case .complete:
            // Already complete, do nothing
            break
        }
    }
    
    func reverseGeocode(coordinate: CLLocationCoordinate2D, isPickup: Bool) {
        Task {
            do {
                let address = try await GeocodingService.shared.reverseGeocode(coordinate)
                await MainActor.run {
                    if isPickup {
                        fromLocation = address
                    } else {
                        toLocation = address
                    }
                }
            } catch {
                print("❌ Reverse geocoding error: \(error)")
            }
        }
    }
    
    func calculateRoute() {
        guard let from = fromCoordinate, let to = toCoordinate else { return }
        
        isCalculatingRoute = true
        
        Task {
            do {
                let routeInfo = try await RouteService.shared.calculateRoute(from: from, to: to)
                await MainActor.run {
                    route = routeInfo
                    isCalculatingRoute = false
                }
            } catch {
                await MainActor.run {
                    print("❌ Route calculation error: \(error)")
                    isCalculatingRoute = false
                }
            }
        }
    }
    
    func useCurrentLocation() {
        if let userLocation = locationManager.userLocation {
            fromCoordinate = userLocation
            reverseGeocode(coordinate: userLocation, isPickup: true)
            selectionMode = .destination
            showingInstructions = true
            region.center = userLocation
        }
    }
    
    func clearPickup() {
        fromCoordinate = nil
        fromLocation = ""
        route = nil
        selectionMode = .pickupLocation
        showingInstructions = true
    }
    
    func clearDestination() {
        toCoordinate = nil
        toLocation = ""
        route = nil
        selectionMode = .destination
        showingInstructions = true
    }
    
    func confirmSelection() {
        dismiss()
    }
}

// MARK: - UIKit Map Wrapper for Tap Handling
struct MapViewRepresentable: UIViewRepresentable {
    @Binding var region: MKCoordinateRegion
    @Binding var fromCoordinate: CLLocationCoordinate2D?
    @Binding var toCoordinate: CLLocationCoordinate2D?
    var onTap: (CLLocationCoordinate2D) -> Void
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.setRegion(region, animated: false)
        
        // Add tap gesture
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap))
        mapView.addGestureRecognizer(tapGesture)
        
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update region
        if mapView.region.center.latitude != region.center.latitude ||
           mapView.region.center.longitude != region.center.longitude {
            mapView.setRegion(region, animated: true)
        }
        
        // Update annotations
        mapView.removeAnnotations(mapView.annotations)
        
        if let from = fromCoordinate {
            let annotation = MKPointAnnotation()
            annotation.coordinate = from
            annotation.title = "Pickup"
            mapView.addAnnotation(annotation)
        }
        
        if let to = toCoordinate {
            let annotation = MKPointAnnotation()
            annotation.coordinate = to
            annotation.title = "Destination"
            mapView.addAnnotation(annotation)
        }
        
        // Draw route if both points exist
        if let from = fromCoordinate, let to = toCoordinate {
            context.coordinator.drawRoute(from: from, to: to, on: mapView)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapViewRepresentable
        
        init(_ parent: MapViewRepresentable) {
            self.parent = parent
        }
        
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MKMapView else { return }
            let location = gesture.location(in: mapView)
            let coordinate = mapView.convert(location, toCoordinateFrom: mapView)
            parent.onTap(coordinate)
        }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            let identifier = "Pin"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
            
            if annotationView == nil {
                annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.canShowCallout = true
            } else {
                annotationView?.annotation = annotation
            }
            
            if let markerView = annotationView as? MKMarkerAnnotationView {
                if annotation.title == "Pickup" {
                    markerView.markerTintColor = .green
                    markerView.glyphImage = UIImage(systemName: "circle.fill")
                } else {
                    markerView.markerTintColor = .red
                    markerView.glyphImage = UIImage(systemName: "mappin.circle.fill")
                }
            }
            
            return annotationView
        }
        
        func drawRoute(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D, on mapView: MKMapView) {
            // Remove existing overlays
            mapView.removeOverlays(mapView.overlays)
            
            Task {
                do {
                    let route = try await RouteService.shared.calculateRoute(from: from, to: to)
                    await MainActor.run {
                        mapView.addOverlay(route.polyline)
                        
                        // Fit map to show entire route
                        let rect = route.polyline.boundingMapRect
                        mapView.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 100, left: 50, bottom: 300, right: 50), animated: true)
                    }
                } catch {
                    print("❌ Route drawing error: \(error)")
                }
            }
        }
        
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = UIColor(red: 128/255, green: 0, blue: 0, alpha: 0.8)
                renderer.lineWidth = 4
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}

// MARK: - Corner Radius Extension
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Preview
#Preview {
    InteractiveMapView(
        fromLocation: .constant(""),
        toLocation: .constant(""),
        fromCoordinate: .constant(nil),
        toCoordinate: .constant(nil)
    )
}

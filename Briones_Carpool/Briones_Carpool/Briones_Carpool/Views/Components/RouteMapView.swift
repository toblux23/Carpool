import SwiftUI
import MapKit

struct RouteMapView: View {
    let fromCoordinate: CLLocationCoordinate2D
    let toCoordinate: CLLocationCoordinate2D
    let fromName: String
    let toName: String
    
    @Environment(\.dismiss) var dismiss
    @State private var region: MKCoordinateRegion
    @State private var route: RouteInfo?
    @State private var isLoadingRoute = true
    
    init(fromCoordinate: CLLocationCoordinate2D, toCoordinate: CLLocationCoordinate2D, fromName: String, toName: String) {
        self.fromCoordinate = fromCoordinate
        self.toCoordinate = toCoordinate
        self.fromName = fromName
        self.toName = toName
        
        // Calculate center point and span to show both locations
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
        NavigationStack {
            ZStack {
                // Map
                ReadOnlyMapView(
                    region: $region,
                    fromCoordinate: fromCoordinate,
                    toCoordinate: toCoordinate,
                    route: route
                )
                .ignoresSafeArea()
                
                VStack {
                    Spacer()
                    
                    // Bottom Info Card
                    VStack(spacing: 16) {
                        // Location Info
                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                Image(systemName: "circle.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 12))
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Pickup Location")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(fromName)
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                Spacer()
                            }
                            
                            HStack(spacing: 12) {
                                Image(systemName: "mappin.circle.fill")
                                    .foregroundColor(.red)
                                    .font(.system(size: 12))
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Destination")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(toName)
                                        .font(.system(size: 14, weight: .semibold))
                                }
                                Spacer()
                            }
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
                            .cornerRadius(12)
                        } else if isLoadingRoute {
                            HStack {
                                ProgressView()
                                Text("Calculating route...")
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(20, corners: [.topLeft, .topRight])
                    .shadow(radius: 10)
                }
            }
            .navigationTitle("Route Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                calculateRoute()
            }
        }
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

// MARK: - Read-Only Map View
struct ReadOnlyMapView: UIViewRepresentable {
    @Binding var region: MKCoordinateRegion
    let fromCoordinate: CLLocationCoordinate2D
    let toCoordinate: CLLocationCoordinate2D
    let route: RouteInfo?
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.setRegion(region, animated: false)
        
        // Enable zoom and pan gestures
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true
        mapView.isPitchEnabled = true
        mapView.isRotateEnabled = true
        
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Update annotations
        mapView.removeAnnotations(mapView.annotations)
        
        // Add pickup annotation
        let fromAnnotation = MKPointAnnotation()
        fromAnnotation.coordinate = fromCoordinate
        fromAnnotation.title = "Pickup"
        mapView.addAnnotation(fromAnnotation)
        
        // Add destination annotation
        let toAnnotation = MKPointAnnotation()
        toAnnotation.coordinate = toCoordinate
        toAnnotation.title = "Destination"
        mapView.addAnnotation(toAnnotation)
        
        // Draw route if available
        if let route = route {
            mapView.removeOverlays(mapView.overlays)
            mapView.addOverlay(route.polyline)
            
            // Fit map to show entire route
            let rect = route.polyline.boundingMapRect
            mapView.setVisibleMapRect(rect, edgePadding: UIEdgeInsets(top: 100, left: 50, bottom: 350, right: 50), animated: true)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: ReadOnlyMapView
        
        init(_ parent: ReadOnlyMapView) {
            self.parent = parent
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

// MARK: - Preview
#Preview {
    RouteMapView(
        fromCoordinate: CLLocationCoordinate2D(latitude: 14.5995, longitude: 120.9842),
        toCoordinate: CLLocationCoordinate2D(latitude: 14.6091, longitude: 121.0223),
        fromName: "Manila",
        toName: "Quezon City"
    )
}

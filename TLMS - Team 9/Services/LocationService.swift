

import Foundation
import CoreLocation
import Supabase
import Combine

@MainActor
class LocationService: NSObject, ObservableObject {
    static let shared = LocationService()
    
    private let locationManager = CLLocationManager()
    private let client = SupabaseService.shared.client
    private let geocoder = CLGeocoder()
    
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var currentLocation: CLLocation?
    @Published var locationData: UserLocationData?
    @Published var isShared: Bool = false
    
    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        
        Task {
            await loadUserLocationData()
        }
    }
    
    // MARK: - Permission Handling
    
    func requestLocationPermission() {
        print("📍 LocationService: Requesting location permission")
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestLocation() {
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else {
            print("⚠️ LocationService: Location permission not granted")
            requestLocationPermission()
            return
        }
        
        print("📍 LocationService: Requesting current location")
        locationManager.requestLocation()
    }
    
    // MARK: - Data Management
    
    func loadUserLocationData() async {
        do {
            let session = try await client.auth.session
            let userId = session.user.id
            
            let data: UserLocationData? = try await client
                .from("user_locations")
                .select()
                .eq("user_id", value: userId)
                .single()
                .execute()
                .value
            
            self.locationData = data
            self.isShared = data?.is_shared ?? false
            
            print("✅ LocationService: Loaded location data - \(data?.city ?? "Not set")")
        } catch {
            print("⚠️ LocationService: No location data found (this is normal for new users)")
            self.locationData = nil
            self.isShared = false
        }
    }
    
    func updateLocationSharing(isShared: Bool) async {
        do {
            let session = try await client.auth.session
            let userId = session.user.id
            
            struct ShareUpdate: Encodable {
                let is_shared: Bool
            }
            
            try await client
                .from("user_locations")
                .update(ShareUpdate(is_shared: isShared))
                .eq("user_id", value: userId)
                .execute()
            
            self.isShared = isShared
            await loadUserLocationData()
            
            print("✅ LocationService: Updated sharing preference to \(isShared)")
        } catch {
            print("❌ LocationService: Failed to update sharing preference")
            dump(error)
        }
    }
    
    // MARK: - Permission Flow Support
    
    func checkIfUserHasBeenPrompted() async -> Bool {
        do {
            let session = try await client.auth.session
            let userId = session.user.id
            
            struct ProfileResponse: Codable {
                let has_been_prompted_for_location: Bool?
            }
            
            let response: ProfileResponse = try await client
                .from("learnerprofiles")
                .select("has_been_prompted_for_location")
                .eq("id", value: userId)
                .single()
                .execute()
                .value
            
            let hasBeenPrompted = response.has_been_prompted_for_location ?? false
            print("📍 LocationService: User has been prompted: \(hasBeenPrompted)")
            return hasBeenPrompted
        } catch {
            print("⚠️ LocationService: Failed to check prompt status, assuming not prompted")
            return false
        }
    }
    
    func markUserAsPrompted() async {
        do {
            let session = try await client.auth.session
            let userId = session.user.id
            
            struct PromptUpdate: Encodable {
                let has_been_prompted_for_location: Bool
            }
            
            try await client
                .from("learnerprofiles")
                .update(PromptUpdate(has_been_prompted_for_location: true))
                .eq("id", value: userId)
                .execute()
            
            print("✅ LocationService: Marked user as prompted for location")
        } catch {
            print("❌ LocationService: Failed to mark user as prompted")
            dump(error)
        }
    }
    
    func requestLocationWithAnalyticsConsent(shareForAnalytics: Bool) async {
        print("📍 LocationService: Requesting location with analytics consent: \(shareForAnalytics)")
        
        // Set the sharing preference
        self.isShared = shareForAnalytics
        
        // Request device location permission
        requestLocationPermission()
        
        // Wait a bit for permission to be granted
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        // If permission granted, request location
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            requestLocation()
        }
    }
    
    private func saveLocation(_ location: CLLocation) async {
        print("📍 LocationService: Geocoding location...")
        
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            guard let placemark = placemarks.first else {
                print("⚠️ LocationService: No placemark found")
                return
            }
            
            let city = placemark.locality ?? placemark.subAdministrativeArea
            let region = placemark.administrativeArea
            let country = placemark.country
            
            print("📍 LocationService: Location - \(city ?? "Unknown"), \(region ?? "Unknown"), \(country ?? "Unknown")")
            
            let session = try await client.auth.session
            let userId = session.user.id
            
            struct LocationInsert: Encodable {
                let user_id: UUID
                let latitude: Double
                let longitude: Double
                let city: String?
                let region: String?
                let country: String?
                let is_shared: Bool
                let updated_at: String
            }
            
            let locationData = LocationInsert(
                user_id: userId,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                city: city,
                region: region,
                country: country,
                is_shared: self.isShared,
                updated_at: Date().ISO8601Format()
            )
            
            // Upsert (insert or update if exists)
            try await client
                .from("user_locations")
                .upsert(locationData)
                .execute()
            
            print("✅ LocationService: Location saved successfully")
            await loadUserLocationData()
            
        } catch {
            print("❌ LocationService: Failed to save location")
            dump(error)
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            print("📍 LocationService: Authorization status changed to \(manager.authorizationStatus.rawValue)")
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        Task { @MainActor in
            print("📍 LocationService: Location updated - \(location.coordinate.latitude), \(location.coordinate.longitude)")
            self.currentLocation = location
            await self.saveLocation(location)
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            print("❌ LocationService: Location error - \(error.localizedDescription)")
        }
    }
}

// MARK: - Models

struct UserLocationData: Codable {
    let id: UUID
    let user_id: UUID
    let latitude: Double?
    let longitude: Double?
    let city: String?
    let region: String?
    let country: String?
    let is_shared: Bool
    let updated_at: String?
    
    var displayLocation: String {
        var components: [String] = []
        if let city = city { components.append(city) }
        if let region = region { components.append(region) }
        if let country = country { components.append(country) }
        return components.isEmpty ? "Not set" : components.joined(separator: ", ")
    }
}

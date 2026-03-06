import Foundation
import MapKit
import Supabase
import Combine

@MainActor
class RegionalAnalyticsViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    @Published var regionalData: [RegionalUserCount] = []
    @Published var isLoading = false
    @Published var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 20.5937, longitude: 78.9629), // India center
        span: MKCoordinateSpan(latitudeDelta: 50, longitudeDelta: 50)
    )
    
    func loadRegionalData() async {
        isLoading = true
        print("🗺️ RegionalAnalyticsViewModel: Loading regional data")
        
        do {
            // Fetch all user locations where sharing is enabled
            let locations: [UserLocationData] = try await client
                .from("user_locations")
                .select()
                .eq("is_shared", value: true)
                .execute()
                .value
            
            print("📍 Found \(locations.count) shared locations")
            
            // Fetch user roles to categorize by learner/educator/admin
            var locationWithRoles: [(location: UserLocationData, role: String)] = []
            
            for location in locations {
                do {
                    struct UserRole: Codable {
                        let role: String
                    }
                    
                    let userRole: UserRole = try await client
                        .from("learnerprofiles")
                        .select("role")
                        .eq("id", value: location.user_id)
                        .single()
                        .execute()
                        .value
                    
                    locationWithRoles.append((location, userRole.role))
                } catch {
                    print("⚠️ Could not fetch role for user \(location.user_id)")
                }
            }
            
            // Group by region
            var regionGroups: [String: RegionalUserCount] = [:]
            
            for (location, role) in locationWithRoles {
                let regionKey = location.region ?? "Unknown"
                
                if var existing = regionGroups[regionKey] {
                    existing.totalUsers += 1
                    if role == "learner" {
                        existing.learnerCount += 1
                    } else if role == "educator" {
                        existing.educatorCount += 1
                    } else if role == "admin" {
                        existing.adminCount += 1
                    }
                    regionGroups[regionKey] = existing
                } else {
                    regionGroups[regionKey] = RegionalUserCount(
                        region: regionKey,
                        country: location.country ?? "Unknown",
                        latitude: location.latitude ?? 0,
                        longitude: location.longitude ?? 0,
                        totalUsers: 1,
                        learnerCount: role == "learner" ? 1 : 0,
                        educatorCount: role == "educator" ? 1 : 0,
                        adminCount: role == "admin" ? 1 : 0
                    )
                }
            }
            
            regionalData = Array(regionGroups.values).sorted { $0.totalUsers > $1.totalUsers }
            
            // Update map region to fit all locations
            if let firstLocation = regionalData.first {
                mapRegion = MKCoordinateRegion(
                    center: CLLocationCoordinate2D(
                        latitude: firstLocation.latitude,
                        longitude: firstLocation.longitude
                    ),
                    span: MKCoordinateSpan(latitudeDelta: 20, longitudeDelta: 20)
                )
            }
            
            print("✅ Loaded \(regionalData.count) regions")
            
        } catch {
            print("❌ RegionalAnalyticsViewModel: Failed to load regional data")
            dump(error)
        }
        
        isLoading = false
    }
}

// MARK: - Models

struct RegionalUserCount: Identifiable {
    let id = UUID()
    let region: String
    let country: String
    let latitude: Double
    let longitude: Double
    var totalUsers: Int
    var learnerCount: Int
    var educatorCount: Int
    var adminCount: Int
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

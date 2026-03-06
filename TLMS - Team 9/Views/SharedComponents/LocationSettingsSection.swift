
import SwiftUI
import CoreLocation

struct LocationSettingsSection: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var locationService = LocationService.shared
    @State private var showPrivacyInfo = false
    
    var body: some View {
        Section(header: Text("Location").foregroundColor(themeManager.colors.textSecondary)) {
            // Current Location Display
            VStack(alignment: .leading, spacing: 8) {
                Label("Current Location", systemImage: "mappin.and.ellipse")
                    .foregroundColor(themeManager.colors.textPrimary)
                
                if let locationData = locationService.locationData {
                    Text(locationData.displayLocation)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                } else {
                    Text("Not set")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textMuted)
                }
            }
            
            // Request/Update Location Button
            Button(action: {
                locationService.requestLocation()
            }) {
                HStack {
                    Image(systemName: locationService.locationData == nil ? "location.fill" : "arrow.clockwise")
                    Text(locationService.locationData == nil ? "Set Location" : "Update Location")
                        .foregroundColor(themeManager.colors.textPrimary)
                }
            }
            
            // Share Location Toggle
            Toggle(isOn: Binding(
                get: { locationService.isShared },
                set: { newValue in
                    Task {
                        await locationService.updateLocationSharing(isShared: newValue)
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Share Location for Analytics")
                    Text("Allow admins to see regional distribution")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
            .tint(themeManager.colors.accentBlue)
            .disabled(locationService.locationData == nil)
            
            // Privacy Info Button
            Button(action: {
                showPrivacyInfo = true
            }) {
                HStack {
                    Image(systemName: "info.circle")
                    Text("Privacy Information")
                        .foregroundColor(themeManager.colors.textPrimary)
                }
            }
        }
        .listRowBackground(themeManager.colors.cardBackground)
        .alert("Privacy Information", isPresented: $showPrivacyInfo) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your location data is optional and used only for regional analytics. You can disable sharing at any time. We store city, region, and country information to show distribution maps to administrators.")
        }
    }
}

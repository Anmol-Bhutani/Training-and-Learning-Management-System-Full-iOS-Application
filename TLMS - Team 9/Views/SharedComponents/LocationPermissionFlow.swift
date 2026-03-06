
import SwiftUI

struct LocationPermissionFlow: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var locationService = LocationService.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var currentStep: PermissionStep = .askToShare
    @State private var isProcessing = false
    
    let onComplete: () -> Void
    
    enum PermissionStep {
        case askToShare
        case askForAnalytics
        case requesting
        case completed
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                if isProcessing {
                    processingView
                } else {
                    switch currentStep {
                    case .askToShare:
                        shareLocationPrompt
                    case .askForAnalytics:
                        analyticsConsentPrompt
                    case .requesting, .completed:
                        EmptyView()
                    }
                }
            }
        }
    }
    
    // MARK: - Step 1: Ask to Share Location
    
    private var shareLocationPrompt: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(themeManager.colors.accentBlue.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "location.fill")
                    .font(.system(size: 50))
                    .foregroundColor(themeManager.colors.accentBlue)
            }
            
            VStack(spacing: 12) {
                Text("Share Your Location?")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("We'd like to personalize your experience based on your location. You can change this anytime in settings.")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            // Buttons
            VStack(spacing: 16) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStep = .askForAnalytics
                    }
                }) {
                    Text("Yes, Share My Location")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(12)
                }
                
                Button(action: {
                    Task {
                        await declineLocationSharing()
                    }
                }) {
                    Text("No Thanks")
                        .font(.system(.body, design: .rounded).weight(.medium))
                        .foregroundColor(themeManager.colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .transition(.opacity.combined(with: .scale))
    }
    
    // MARK: - Step 2: Analytics Consent
    
    private var analyticsConsentPrompt: some View {
        VStack(spacing: 32) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(themeManager.colors.accentBlue.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 50))
                    .foregroundColor(themeManager.colors.accentBlue)
            }
            
            VStack(spacing: 12) {
                Text("Help Us Improve")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("Would you like to share your location data for analytics? This helps us understand our user community better and improve the platform.")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            // Buttons
            VStack(spacing: 16) {
                Button(action: {
                    Task {
                        await acceptWithAnalytics()
                    }
                }) {
                    Text("Yes, Share for Analytics")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(12)
                }
                
                Button(action: {
                    Task {
                        await acceptWithoutAnalytics()
                    }
                }) {
                    Text("No, Keep Private")
                        .font(.system(.body, design: .rounded).weight(.medium))
                        .foregroundColor(themeManager.colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .transition(.opacity.combined(with: .scale))
    }
    
    // MARK: - Processing View
    
    private var processingView: some View {
        VStack(spacing: 24) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(themeManager.colors.accentBlue)
            
            Text("Setting up your preferences...")
                .font(.system(.headline, design: .rounded))
                .foregroundColor(themeManager.colors.textSecondary)
        }
    }
    
    // MARK: - Actions
    
    private func declineLocationSharing() async {
        isProcessing = true
        
        // Mark user as prompted without requesting location
        await locationService.markUserAsPrompted()
        
        // Small delay for UX
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        isProcessing = false
        onComplete()
        dismiss()
    }
    
    private func acceptWithAnalytics() async {
        isProcessing = true
        currentStep = .requesting
        
        // Request location with analytics consent
        await locationService.requestLocationWithAnalyticsConsent(shareForAnalytics: true)
        await locationService.markUserAsPrompted()
        
        // Small delay for UX
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        isProcessing = false
        currentStep = .completed
        onComplete()
        dismiss()
    }
    
    private func acceptWithoutAnalytics() async {
        isProcessing = true
        currentStep = .requesting
        
        // Request location without analytics consent
        await locationService.requestLocationWithAnalyticsConsent(shareForAnalytics: false)
        await locationService.markUserAsPrompted()
        
        // Small delay for UX
        try? await Task.sleep(nanoseconds: 500_000_000)
        
        isProcessing = false
        currentStep = .completed
        onComplete()
        dismiss()
    }
}

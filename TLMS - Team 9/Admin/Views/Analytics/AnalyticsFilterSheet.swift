import SwiftUI

struct AnalyticsFilterSheet: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = AnalyticsFilterViewModel()
    @Environment(\.presentationMode) var presentationMode
    
    // Callback to pass data back to the parent view
    var onApply: (String?) -> Void
    
    var body: some View {
        ZStack {
            // Background - Dark Gradient matching App Theme
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Header
                headerView
                
                // Content
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // Educator Filter
                        VStack(alignment: .leading, spacing: 12) {
                            Text("EDUCATOR")
                                .font(.caption.weight(.bold))
                                .foregroundColor(themeManager.colors.textSecondary)
                                .tracking(1)
                            
                            Menu {
                                Button("All Educators") {
                                    viewModel.selectedEducator = nil
                                }
                                
                                Divider()
                                
                                ForEach(viewModel.educators, id: \.self) { educator in
                                    Button(educator) {
                                        viewModel.selectedEducator = educator
                                    }
                                }
                            } label: {
                                CustomDropdownLabel(title: viewModel.selectedEducator ?? "All Educators")
                                    .environmentObject(themeManager)
                            }
                        }
                        
                        Spacer(minLength: 20)
                        
                        // Actions
                        VStack(spacing: 16) {
                            Button(action: {
                                viewModel.applyFilters { educator in
                                    onApply(educator)
                                    presentationMode.wrappedValue.dismiss()
                                }
                            }) {
                                Text("Apply Filters")
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(themeManager.colors.accentBlue)
                                    .cornerRadius(12)
                            }
                            
                            Button(action: {
                                withAnimation {
                                    viewModel.resetFilters()
                                }
                            }) {
                                Text("Reset Filters")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(themeManager.colors.accentBlue)
                            }
                        }
                        .padding(.top, 20)
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.top, 10)
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        ZStack {
            // Drag Indicator
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 10)
            
            HStack {
                Text("Filters")
                    .font(.title3.weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Spacer()
                
                Button(action: {
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(Color.gray.opacity(0.5))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
    }
}

// MARK: - Subcomponents

struct FilterPill: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .white : themeManager.colors.textSecondary)
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .background(
                    isSelected ? themeManager.colors.accentBlue : themeManager.colors.borderColor.opacity(0.1)
                )
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.clear : themeManager.colors.borderColor, lineWidth: 1)
                )
        }
    }
}

struct CustomDropdownLabel: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(themeManager.colors.textPrimary)
            Spacer()
            Image(systemName: "chevron.down")
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .padding()
        .background(themeManager.colors.borderColor.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

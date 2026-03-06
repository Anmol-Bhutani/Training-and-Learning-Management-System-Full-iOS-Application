import SwiftUI

struct ThemeSelectionView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            AppColors.dashboardBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Custom Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(AppColors.accentBlue)
                    }
                    Spacer()
                    Text("Theme Selection")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    // Placeholder for balance
                    Image(systemName: "chevron.left")
                        .opacity(0)
                }
                .padding()
                .background(AppColors.cardBackground)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Choose a theme that works best for your vision. These themes are designed to be accessible for different types of color vision deficiencies.")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                            .padding(.horizontal)
                            .padding(.top, 20)
                        
                        VStack(spacing: 12) {
                            ForEach(ColorTheme.allCases) { theme in
                                ThemeOptionRow(
                                    theme: theme,
                                    isSelected: themeManager.currentTheme == theme,
                                    action: {
                                        withAnimation {
                                            themeManager.currentTheme = theme
                                        }
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        Spacer(minLength: 40)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .tabBar)
    }
}

struct ThemeOptionRow: View {
    let theme: ColorTheme
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Theme Preview Dots
                HStack(spacing: 4) {
                    Circle().fill(getColors(for: theme).accentBlue).frame(width: 12, height: 12)
                    Circle().fill(getColors(for: theme).statusSuccess).frame(width: 12, height: 12)
                    Circle().fill(getColors(for: theme).statusDanger).frame(width: 12, height: 12)
                }
                .padding(8)
                .background(getColors(for: theme).dashboardBackground)
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.1), lineWidth: 1))
                
                Text(theme.rawValue)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppColors.accentBlue)
                        .font(.title3)
                } else {
                    Circle()
                        .stroke(AppColors.textMuted, lineWidth: 2)
                        .frame(width: 22, height: 22)
                }
            }
            .padding()
            .background(AppColors.cardBackground)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? AppColors.accentBlue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func getColors(for theme: ColorTheme) -> AppThemeColors {
        switch theme {
        case .standard: return .standard
        case .deuteranopia: return .deuteranopia
        case .protanopia: return .protanopia
        case .tritanopia: return .tritanopia
        }
    }
}

#Preview {
    ThemeSelectionView()
        .environmentObject(ThemeManager.shared)
}

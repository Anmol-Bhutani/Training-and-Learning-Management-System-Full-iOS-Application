import SwiftUI

struct ExportReportSheet: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = ExportReportViewModel()
    
    // Data injection
    var stats: [AnalyticsStat]
    var performance: [CoursePerformance]
    var trends: [EnrollmentTrend]
    var regions: [RegionalCount]
    
    var onConfirm: (ExportFormat) -> Void
    var onCancel: () -> Void
    
    var body: some View {
        ZStack {
            // Background - Dark Navy/Blue Gradient matching Analytics
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Drag Handle
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)
                
                // Header
                VStack(spacing: 8) {
                    Text("Export Report")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text("Your analytics report will be exported in the selected format.")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                // Format Options
                VStack(spacing: 16) {
                    ForEach(ExportFormat.allCases, id: \.self) { format in
                        FormatOptionCard(
                            format: format,
                            isSelected: viewModel.selectedFormat == format,
                            action: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    viewModel.selectedFormat = format
                                }
                            }
                        )
                        .environmentObject(themeManager)
                    }
                }
                .padding(.horizontal)
                
                Spacer()
                
                // Actions
                VStack(spacing: 16) {
                    // Export Button with ShareLink logic
                    if let fileURL = generateReportURL() {
                        ShareLink(item: fileURL) {
                            Text("Export \(viewModel.selectedFormat.rawValue)")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(themeManager.colors.accentBlue)
                                .cornerRadius(12)
                                .shadow(color: themeManager.colors.accentBlue.opacity(0.3), radius: 8, x: 0, y: 4)
                        }
                    } else {
                        Button(action: {}) {
                            Text("Preparing Report...")
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(themeManager.colors.textMuted)
                                .cornerRadius(12)
                        }
                        .disabled(true)
                    }
                    
                    Button(action: {
                        onCancel()
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Text("Cancel")
                            .font(.system(.body, design: .rounded).weight(.medium))
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
    }
    
    private func generateReportURL() -> URL? {
        switch viewModel.selectedFormat {
        case .pdf:
            return ReportGenerator.shared.generatePDF(stats: stats, performance: performance, trends: trends, regions: regions)
        case .csv:
            return ReportGenerator.shared.generateCSV(stats: stats, performance: performance, trends: trends, regions: regions)
        }
    }
}

private struct FormatOptionCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let format: ExportFormat
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(themeManager.colors.borderColor.opacity(0.1))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: format.iconName)
                        .font(.title3)
                        .foregroundColor(isSelected ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                }
                
                // Text
                VStack(alignment: .leading, spacing: 4) {
                    Text(format.title)
                        .font(.system(.body, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text(format.subtitle)
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                Spacer()
                
                // Radio Button
                ZStack {
                    Circle()
                        .stroke(isSelected ? themeManager.colors.accentBlue : themeManager.colors.textMuted.opacity(0.5), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    
                    if isSelected {
                        Circle()
                            .fill(themeManager.colors.accentBlue)
                            .frame(width: 14, height: 14)
                    }
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(themeManager.colors.cardBackground.opacity(0.6)) // Glass/Dark Card
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? themeManager.colors.accentBlue : themeManager.colors.borderColor, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}



import SwiftUI
import Combine

struct LessonRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let lesson: LessonModel
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            iconView
            
            VStack(alignment: .leading, spacing: 6) {
                // Header (Info)
                HStack {
                    Text(lesson.info)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(themeManager.colors.accentBlue)
                }
                
                // Title
                Text(lesson.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                    .lineLimit(1)
                
                // Sub Info
                HStack(spacing: 4) {
                    Text("\(lesson.type.rawValue.uppercased()) •")
                    Text(lesson.subInfo)
                }
                .font(.caption2)
                .foregroundColor(themeManager.colors.textMuted)
            }
            
            Spacer()
            
            // Drag handle / Menu
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 16))
                .foregroundColor(themeManager.colors.textSecondary.opacity(0.5))
        }
        .padding(16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    private var iconView: some View {
        ZStack {
            Circle()
                .fill(typeColor.opacity(0.15))
                .frame(width: 48, height: 48)
            
            Image(systemName: lesson.type.icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(typeColor)
        }
    }
    
    private var typeColor: Color {
        switch lesson.type {
        case .video: return themeManager.colors.accentPurple
        case .pdf: return themeManager.colors.statusDanger
        case .quiz: return themeManager.colors.statusSuccess
        case .text: return themeManager.colors.textSecondary
        case .ppt: return themeManager.colors.statusWarning
        }
    }
}


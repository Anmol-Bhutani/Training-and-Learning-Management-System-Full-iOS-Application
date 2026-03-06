
import SwiftUI

struct ContentTypeCard: View {
    let type: ContentType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Spacer()
                
                // Icon
                ZStack {
                    Circle()
                        .fill(isSelected ? AppColors.accentBlue : Color.white.opacity(0.1))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: type.icon)
                        .font(.system(size: 20))
                        .foregroundColor(isSelected ? .white : AppColors.accentBlue)
                }
                
                Text(type.rawValue)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                
                Spacer()
            }
            .frame(height: 120)
            .frame(maxWidth: .infinity)
            .background(AppColors.cardBackground)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? AppColors.accentBlue : Color.white.opacity(0.1), lineWidth: isSelected ? 2 : 1)
            )
            .overlay(
                // Checkmark Overlay
                Group {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(AppColors.accentBlue)
                            .padding(8)
                    }
                },
                alignment: .topTrailing
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

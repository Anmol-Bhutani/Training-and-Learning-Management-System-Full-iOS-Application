
import SwiftUI

struct ModuleRowView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let module: ModuleModel
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Module \(String(format: "%02d", module.number))")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(themeManager.colors.accentBlue)
                }
                
                Text(module.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Image(systemName: "text.book.closed")
                        Text("\(module.lessonCount) Lessons")
                    }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                        Text(module.duration)
                    }
                }
                .font(.caption)
                .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            // Action Icon
            if module.status == "Draft" {
                Image(systemName: "pencil")
                    .foregroundColor(themeManager.colors.textSecondary)
                    .padding(8)
                    .background(themeManager.colors.inputBackground)
                    .clipShape(Circle())
            } else {
                Image(systemName: "chevron.right")
                    .foregroundColor(themeManager.colors.textSecondary)
                    .padding(8)
                    .background(themeManager.colors.inputBackground)
                    .clipShape(Circle())
            }
        }
        .padding(16)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    module.status == "Published" ? themeManager.colors.accentBlue.opacity(0.3) : themeManager.colors.borderColor,
                    lineWidth: 1
                )
        )
        .overlay(
            module.status == "Published" ?
            HStack {
                Rectangle()
                    .fill(themeManager.colors.accentBlue)
                    .frame(width: 4)
                    .cornerRadius(2, corners: [.topLeft, .bottomLeft])
                Spacer()
            } : nil
        )
    }
}

// Extension for corner radius on specific corners
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

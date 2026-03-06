
import SwiftUI
import Combine

struct MaintenanceView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            AppColors.primaryGradient
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image(systemName: "hammer.fill")
                    .font(.system(size: 80))
                    .foregroundColor(AppColors.accentBlue)
                    .shadow(color: AppColors.accentBlue.opacity(0.3), radius: 10)
                
                VStack(spacing: 12) {
                    Text("Under Construction")
                        .font(.system(.title, design: .rounded))
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("We're working hard to bring this feature to life. Please check back soon!")
                        .font(.system(.body, design: .rounded))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                
                Button(action: {
                    dismiss()
                }) {
                    Text("Go Back")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .background(AppColors.accentBlue)
                        .cornerRadius(12)
                }
                .padding(.top, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.white)
                        .fontWeight(.bold)
                }
            }
        }
    }
}

#Preview {
    MaintenanceView()
}


import SwiftUI

struct EngagementStatsView: View {
    @Environment(\.presentationMode) var presentationMode
    let student: EducatorDashboardService.EnrolledStudent
    
    var course: Course? = nil
    
    var body: some View {
        ZStack {
            Color.dashboardBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: {
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                    }
                    
                    Text(course?.title ?? "Engagement Stats")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                    
                    // Spacer
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20))
                        .foregroundColor(.clear)
                }
                .padding()
                
                ScrollView {
                    VStack(spacing: 24) {
                        
                        // Student Profile Header
                        VStack(spacing: 8) {
                            if let imageUrl = student.imageName, let url = URL(string: imageUrl) {
                                AsyncImage(url: url) { image in
                                    image.resizable().scaledToFill()
                                } placeholder: {
                                    Color.gray
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                            } else {
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 80, height: 80)
                                    .foregroundColor(.gray)
                            }
                            
                            Text(student.name)
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            Text("Enrolled: \(formatDate(student.enrolledDate))")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical)

                        // Empty State for now
                        Text("No detailed engagement data available.")
                            .foregroundColor(.gray)
                            .padding()
                        
                        Spacer()
                    }
                    .padding(.top)
                }
            }
        }
        .navigationBarHidden(true)
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

import SwiftUI

struct LearnerEnrollmentDetailView: View {
    @Environment(\.presentationMode) var presentationMode
    
    let student: EducatorDashboardService.EnrolledStudent
    @State private var enrollments: [EducatorDashboardService.LearnerEnrollment] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    
    var body: some View {
        ZStack {
            Color.dashboardBackground
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                header
                
                // Student Profile Section
                studentProfile
                
                // Enrollments List
                enrollmentsList
            }
        }
        .navigationBarHidden(true)
        .task {
            await loadEnrollments()
        }
    }
    
    private var header: some View {
        HStack {
            Button(action: { presentationMode.wrappedValue.dismiss() }) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Back")
                }
                .foregroundColor(Color(hex: "#00C2FF"))
            }
            Spacer()
        }
        .padding()
    }
    
    private var studentProfile: some View {
        VStack(spacing: 12) {
            // Avatar
            if let imageUrl = student.imageName, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Color.gray
                    }
                }
                .frame(width: 80, height: 80)
                .clipShape(Circle())
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .foregroundColor(.gray)
                    .background(Circle().fill(Color.white))
            }
            
            Text(student.name)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
        .padding(.vertical)
    }
    
    private var enrollmentsList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("ENROLLED COURSES")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.gray)
                    .padding(.horizontal)
                
                if isLoading {
                    ProgressView().padding()
                        .frame(maxWidth: .infinity)
                } else if let error = errorMessage {
                    Text(error).foregroundColor(.red).padding()
                } else if enrollments.isEmpty {
                    Text("No enrollments found.")
                        .foregroundColor(.gray)
                        .padding()
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(enrollments) { enrollment in
                            NavigationLink(destination: StudentPerformanceView(
                                studentName: student.name,
                                courseTitle: enrollment.courseTitle,
                                studentID: student.id.uuidString,
                                courseID: enrollment.courseId
                            )) {
                                enrollmentRow(enrollment)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    private func enrollmentRow(_ enrollment: EducatorDashboardService.LearnerEnrollment) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(enrollment.courseTitle)
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text("Enrolled \(formatDate(enrollment.enrolledDate))")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(Int(enrollment.progress))%")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: "#00C2FF"))
                
                Text(enrollment.progress >= 100 ? "Completed" : "In Progress")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(12)
    }
    
    private func loadEnrollments() async {
        do {
            let educatorID = try await AuthService.shared.currentUserID()
            enrollments = try await EducatorDashboardService.shared.fetchLearnerEnrollments(learnerID: student.id, educatorID: educatorID)
            isLoading = false
        } catch {
            errorMessage = "Failed to load enrollments"
            isLoading = false
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

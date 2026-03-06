
import SwiftUI

struct EnrolledStudentsView: View {
    @Environment(\.presentationMode) var presentationMode

    var course: Course? = nil
    var isNavigable: Bool = true
    
    @StateObject private var vm = EnrolledStudentsViewModel()
    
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
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Dashboard")
                        }
                        .foregroundColor(Color(hex: "#00C2FF"))
                    }
                    
                    Spacer()
                    

                }
                .padding()
                
                // Title
                HStack {
                    Text(course?.title ?? "Enrolled Students")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom)
                
                // Score Distribution
                 if !vm.distribution.isEmpty {
                     BarChart(data: vm.distribution, title: "Score Distribution")
                         .padding(.horizontal)
                         .padding(.bottom, 20)
                 }
                // Recent Enrollments Label
                HStack {
                    Text("RECENT ENROLLMENTS")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.gray)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
                
                // List
                ScrollView {
                    if vm.isLoading {
                        ProgressView().padding()
                    } else if vm.students.isEmpty {
                        Text("No students enrolled yet.")
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(vm.students) { student in
                                if let course = course {
                                    NavigationLink(destination: StudentPerformanceView(
                                        studentName: student.name,
                                        courseTitle: course.title,
                                        studentID: student.id.uuidString,
                                        courseID: course.id
                                    )) {
                                        EnrolledStudentRow(student: student, showChevron: true, showCourseName: false)
                                    }
                                } else {
                                    NavigationLink(destination: LearnerEnrollmentDetailView(student: student)) {
                                        EnrolledStudentRow(student: student, showChevron: true, showCourseName: true)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                Spacer()
                
                // Footer
                // Footer

            }
        }
        .navigationBarHidden(true)
        .task {
            await vm.fetchStudents(courseID: course?.id)
        }
    }
}

// MARK: - Models

struct Student: Identifiable {
    let id: String
    let name: String
    let courseName: String
    let enrolledDate: String
    let moduleScores: [ModuleScore]
    let isTopPerformer: Bool
    let imageName: String
}

struct ModuleScore: Identifiable {
    let id = UUID()
    let name: String
    let score: Double
    let color: Color
}

// MARK: - Components

struct EnrolledStudentRow: View {
    let student: EducatorDashboardService.EnrolledStudent
    var showChevron: Bool = false
    var showCourseName: Bool = true
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            if let imageUrl = student.imageName, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color.gray
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(Circle())
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .frame(width: 48, height: 48)
                    .foregroundColor(.gray)
                    .background(Circle().fill(Color.white))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(student.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack(spacing: 8) {
                    if showCourseName {
                        Text(student.courseName)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue.opacity(0.8))
                        
                        Text("•")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }

                    Text("Enrolled \(formatDate(student.enrolledDate))")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
            
            if showChevron {
                Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.gray)
            }
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(12)
    }
    
    func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

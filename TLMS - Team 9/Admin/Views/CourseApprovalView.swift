import SwiftUI

struct CourseApprovalView: View {
    @StateObject private var viewModel = AdminCoursesViewModel()
    @State private var searchText = ""
    @State private var selectedStatus: String? = nil
    @Environment(\.presentationMode) var presentationMode
    
    var displayCourses: [AdminCourseModel] {
        viewModel.courses
    }
    
    var filteredCourses: [AdminCourseModel] {
        var courses = displayCourses
        
        // Filter by status
        if let status = selectedStatus {
            if status == "other" {
                courses = courses.filter { 
                    let s = $0.status.lowercased()
                    return s == "rejected" || s == "suspended" 
                }
            } else {
                courses = courses.filter { $0.status.lowercased() == status.lowercased() }
            }
        }
        
        // Search filter
        if !searchText.isEmpty {
            courses = courses.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.instructorName.localizedCaseInsensitiveContains(searchText) ||
                $0.category.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return courses
    }
    
    var body: some View {
        ZStack {
            AppColors.primaryGradient
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppColors.textSecondary)
                    TextField("", text: $searchText, prompt: Text("Search by learner or course").foregroundColor(AppColors.textMuted))
                        .foregroundColor(AppColors.textPrimary)
                }
                .padding(14)
                .background(AppColors.cardBackground)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppColors.borderColor, lineWidth: 1)
                )
                .padding(.horizontal)
                .padding(.top)
                
                // Filter pickers (Native Segmented Style)
                Picker("Status", selection: $selectedStatus) {
                    Text("All").tag(nil as String?)
                    Text("Active").tag("active" as String?)
                    Text("Pending").tag("pending" as String?)
                    Text("Other").tag("other" as String?)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                
                // Courses list
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(filteredCourses) { course in
                            NavigationLink(destination: AdminCourseDetailView(viewModel: viewModel, course: course)) {
                                CourseApprovalCard(course: course)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        
                        if filteredCourses.isEmpty {
                            EmptyStateView(
                                icon: "book.closed.fill",
                                title: "No Courses",
                                message: "No courses match your search or filter."
                            )
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Course Management")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(AppColors.textPrimary)
            }
        }
        .onAppear {
            Task {
                await viewModel.fetchCourses()
            }
        }
    }
}

// MARK: - Course Approval Card Component
struct CourseApprovalCard: View {
    let course: AdminCourseModel
    
    var statusColor: Color {
        switch course.status.lowercased() {
        case "active": return AppColors.statusSuccess
        case "rejected": return AppColors.statusDanger
        case "suspended", "pending": return AppColors.statusWarning
        default: return .gray
        }
    }
    
    var statusIcon: String {
        switch course.status.lowercased() {
        case "active": return "checkmark.circle.fill"
        case "pending": return "clock.fill"
        case "rejected": return "xmark.circle.fill"
        case "suspended": return "pause.circle.fill"
        default: return "questionmark.circle.fill"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Status Icon
            Image(systemName: statusIcon)
                .font(.system(size: 20))
                .foregroundColor(statusColor)
                .frame(width: 48, height: 48)
                .background(statusColor.opacity(0.12))
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(course.title)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(AppColors.textPrimary)
                Text(course.category + " • " + course.level)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            Text(course.status.capitalized)
                .font(.system(.caption2, design: .rounded).weight(.bold))
                .foregroundColor(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.1))
                .cornerRadius(6)
        }
        .padding(14)
        .background(AppColors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppColors.borderColor, lineWidth: 1)
        )
        .padding(.horizontal)
    }
}



import SwiftUI

struct CourseListView: View {
    @Environment(\.presentationMode) var presentationMode
    
    @StateObject private var vm = CourseListViewModel()
    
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
                    
                    Text("All Courses")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                    
                    // Edit button removed
                }
                .padding()
                
                // Content
                ScrollView {
                    if vm.isLoading {
                        ProgressView().padding()
                    } else if vm.courses.isEmpty {
                        Text("No courses found.")
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        VStack(spacing: 16) {
                            ForEach(Array(vm.courses.enumerated()), id: \.element.id) { index, course in
                                // Adapt service model to view model
                                let colors: [Color] = [
                                    Color(hex: "#00C2FF"), // Blue
                                    Color(hex: "#8B5CF6"), // Purple
                                    Color(hex: "#F59E0B")  // Orange
                                ]
                                let color = colors[index % colors.count]
                                
                                let viewCourse = Course(
                                    id: course.id,
                                    title: course.title,
                                    status: course.status,
                                    studentCount: course.studentCount,
                                    rating: course.rating,
                                    color: color
                                )
                                
                                NavigationLink(destination: EnrolledStudentsView(course: viewCourse, isNavigable: true)) {
                                    CourseCard(course: viewCourse)
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 16)
                    }
                }
                
                Spacer()
                
                Spacer()
            }
        }
        .navigationBarHidden(true)

        .task {
            await vm.fetchCourses()
        }
    }
}

// MARK: - Models

struct Course: Identifiable {
    let id: UUID
    let title: String
    let status: String
    let studentCount: Int
    let rating: Double
    let color: Color
}

// MARK: - Components

struct CourseCard: View {
    let course: Course
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon
            Image(systemName: "book.fill")
                .font(.system(size: 24))
                .foregroundColor(course.color)
                .frame(width: 50, height: 50)
                .background(course.color.opacity(0.1))
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(course.title)
                    .font(.headline)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
    }
}



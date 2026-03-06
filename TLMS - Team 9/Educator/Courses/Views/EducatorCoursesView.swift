

import SwiftUI

@MainActor
struct EducatorCoursesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = EducatorCoursesViewModel()
    @State private var showingCreateCourse = false
    
    init() { }
    
    var body: some View {
        NavigationStack {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Custom Header
                    headerView
                    
                    VStack(spacing: 24) {
                        // Search Bar
                        searchBar
                        
                        // Filter Tabs
                        filterTabs
                        
                        // Courses List
                        coursesList
                    }
                    .padding(.top, 24)
                }
            }
        }
        .fullScreenCover(isPresented: $showingCreateCourse) {
            CreateCourseView { newCourse in
                viewModel.addCourse(newCourse)
            }
            .environmentObject(themeManager)
        }
        .onAppear {
            Task {
                await viewModel.loadCourses()
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            Text("My Courses")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            Button(action: {
                showingCreateCourse = true
            }) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(themeManager.colors.accentBlue)
                    .clipShape(Circle())
                    .shadow(color: themeManager.colors.accentBlue.opacity(0.3), radius: 8, x: 0, y: 4)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 10)
    }
    
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(themeManager.colors.textSecondary)
                .font(.system(size: 18))
            
            ZStack(alignment: .leading) {
                if viewModel.searchText.isEmpty {
                    Text("Search by title...")
                        .foregroundColor(themeManager.colors.textMuted)
                }
                TextField("", text: $viewModel.searchText)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .tint(themeManager.colors.accentBlue)
            }
            
            if !viewModel.searchText.isEmpty {
                Button(action: { viewModel.searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(themeManager.colors.textSecondary)
                }
            }
        }
        .padding(14)
        .background(themeManager.colors.inputBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
        .padding(.horizontal, 24)
    }
    
    private var filterTabs: some View {
        Picker("Filter", selection: $viewModel.selectedTab) {
            ForEach(EducatorCoursesViewModel.CourseTab.allCases, id: \.self) { tab in
                Text(tab.rawValue)
                    .tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 24)
    }
    
    private var coursesList: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                ForEach(viewModel.filteredCourses) { course in
                    NavigationLink(destination: ModulesView(course: course)) {
                        CourseCardView(
                            course: course,
                            modulesAndLessons: viewModel.getCounts(for: course),
                            learnerCount: viewModel.getLearnerCount(for: course),
                            onDelete: {
                                withAnimation {
                                    viewModel.deleteCourse(course)
                                }
                            },
                            onArchive: {
                                withAnimation {
                                    viewModel.archiveCourse(course)
                                }
                            },
                            onActivate: {
                                withAnimation {
                                    if course.status.lowercased() == "suspended" {
                                        viewModel.requestUnsuspend(course)
                                    } else {
                                        viewModel.activateCourse(course)
                                    }
                                }
                            }
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(24)
            .padding(.bottom, 80)
        }
    }
}

// Helper extension for UIColor hex
extension UIColor {
    convenience init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var hexNumber: UInt64 = 0
        
        if scanner.scanHexInt64(&hexNumber) {
            let r = Double((hexNumber & 0xff0000) >> 16) / 255
            let g = Double((hexNumber & 0x00ff00) >> 8) / 255
            let b = Double(hexNumber & 0x0000ff) / 255
            self.init(red: r, green: g, blue: b, alpha: 1)
        } else {
            self.init(red: 0, green: 0, blue: 0, alpha: 1)
        }
    }
}

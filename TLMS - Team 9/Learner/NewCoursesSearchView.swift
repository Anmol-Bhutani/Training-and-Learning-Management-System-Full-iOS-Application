
import SwiftUI

struct NewCoursesSearchView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = NewCoursesSearchViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var isFilterSheetPresented = false

    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // MARK: - Header
                headerView

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Results + Sort
                        resultsHeader

                        // Related Chips
                        if !viewModel.relatedCategories.isEmpty {
                            relatedChips
                        }

                        // Top Match
                        if let topMatch = viewModel.topMatch {
                            NavigationLink(destination: CourseDetailView(course: topMatch).environmentObject(themeManager)) {
                                topMatchCard(course: topMatch)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }

                        // All Courses
                        allCoursesSection
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $isFilterSheetPresented) {
            filterSheet
                .presentationDetents([.medium])
        }
    }
}

// MARK: - Filter Sheet
extension NewCoursesSearchView {
    var filterSheet: some View {
        ZStack {
            themeManager.colors.cardBackground.ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 25) {
                HStack {
                    Text("Filter Courses")
                        .font(.title3.bold())
                        .foregroundColor(themeManager.colors.textPrimary)
                    Spacer()
                    Button("Reset") {
                        viewModel.selectedLevel = "All"
                        viewModel.selectedCategory = "All"
                    }
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.accentBlue)
                }
                .padding(.bottom, 5)
                
                // Level Filter
                VStack(alignment: .leading, spacing: 12) {
                    Text("Difficulty Level")
                        .font(.subheadline.bold())
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(viewModel.levels, id: \.self) { level in
                                filterChip(text: level, isSelected: viewModel.selectedLevel == level) {
                                    viewModel.selectedLevel = level
                                }
                            }
                        }
                    }
                }
                
                // Category Filter
                VStack(alignment: .leading, spacing: 12) {
                    Text("Category")
                        .font(.subheadline.bold())
                        .foregroundColor(themeManager.colors.textSecondary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(viewModel.categories, id: \.self) { category in
                                filterChip(text: category, isSelected: viewModel.selectedCategory == category) {
                                    viewModel.selectedCategory = category
                                }
                            }
                        }
                    }
                }
                
                Spacer()
                
                Button(action: {
                    isFilterSheetPresented = false
                }) {
                    Text("Apply Filters")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.accentBlue)
                        .cornerRadius(15)
                }
            }
            .padding(30)
        }
    }
    
    func filterChip(text: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.subheadline)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(isSelected ? themeManager.colors.accentBlue : themeManager.colors.textPrimary.opacity(0.1))
                .foregroundColor(isSelected ? .white : themeManager.colors.textPrimary)
                .cornerRadius(12)
        }
    }
}

// MARK: - Header
extension NewCoursesSearchView {
    var headerView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 15) {
                Button(action: {
                    dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .font(.title3)
                }

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(themeManager.colors.textMuted)

                    TextField("Search courses...", text: $viewModel.searchText)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .autocorrectionDisabled()
                        .onSubmit {
                            viewModel.addToRecentSearches(viewModel.searchText)
                        }

                    if !viewModel.searchText.isEmpty {
                        Button(action: {
                            viewModel.clearSearch()
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(themeManager.colors.textMuted)
                        }
                    }
                }
                .padding(10)
                .background(themeManager.colors.textPrimary.opacity(0.1))
                .cornerRadius(25)

                Button(action: {
                    isFilterSheetPresented = true
                }) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .font(.title3)
                }
            }
            .padding(.horizontal)

            // Recent Searches
            if !viewModel.recentSearches.isEmpty && viewModel.searchText.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(viewModel.recentSearches, id: \.self) { search in
                            recentChip(search)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
        .padding(.vertical)
        .background(themeManager.colors.background.opacity(0.95))
    }

    func recentChip(_ text: String) -> some View {
        Button(action: {
            viewModel.searchText = text
            viewModel.addToRecentSearches(text)
        }) {
            HStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath")
                Text(text)
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(themeManager.colors.textPrimary.opacity(0.1))
            .cornerRadius(12)
            .foregroundColor(themeManager.colors.textPrimary)
        }
    }
}

// MARK: - Results Header
extension NewCoursesSearchView {
    var resultsHeader: some View {
        HStack {
            Text("\(viewModel.resultsCount) Results Found")
                .foregroundColor(themeManager.colors.textPrimary)
                .font(.subheadline.bold())

            Spacer()

            Menu {
                Button("Relevance") { viewModel.sortOption = "Relevance" }
                Button("Rating") { viewModel.sortOption = "Rating" }
                Button("Duration") { viewModel.sortOption = "Duration" }
            } label: {
                HStack(spacing: 4) {
                    Text("Sort by \(viewModel.sortOption)")
                    Image(systemName: "chevron.down")
                }
                .font(.caption)
                .foregroundColor(themeManager.colors.accentBlue)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(themeManager.colors.accentBlue.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .padding(.top, 10)
    }
}

// MARK: - Related Chips
extension NewCoursesSearchView {
    var relatedChips: some View {
        HStack(spacing: 8) {
            Text("Related:")
                .foregroundColor(themeManager.colors.textMuted)
                .font(.caption)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.relatedCategories, id: \.self) { category in
                        relatedChip(category)
                    }
                }
            }
        }
    }

    func relatedChip(_ text: String) -> some View {
        Button(action: {
            viewModel.searchText = text
            viewModel.addToRecentSearches(text)
        }) {
            Text(text)
                .font(.caption)
                .foregroundColor(themeManager.colors.accentBlue)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(themeManager.colors.accentBlue.opacity(0.15))
                .cornerRadius(20)
        }
    }
}

// MARK: - Top Match Card
extension NewCoursesSearchView {
    func topMatchCard(course: CourseModel) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(themeManager.colors.statusWarning)
                Text("Recommended Match")
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.headline)
                
                Spacer()
                
                Text("\(course.match_percentage)% Match")
                    .font(.caption.bold())
                    .foregroundColor(themeManager.colors.accentBlue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(themeManager.colors.accentBlue.opacity(0.2))
                    .cornerRadius(8)
            }

            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [themeManager.colors.accentBlue.opacity(0.4), themeManager.colors.cardBackground],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 160)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("★ \(String(format: "%.1f", course.rating)) (\(course.review_count ?? 0))")
                            .font(.caption.bold())
                            .padding(6)
                            .background(Color.black.opacity(0.3)) // Keep dark for contrast
                            .cornerRadius(8)
                        
                        if course.is_top_match {
                            Text("BESTSELLER")
                                .font(.system(size: 10, weight: .bold))
                                .padding(6)
                                .background(themeManager.colors.accentBlue)
                                .cornerRadius(8)
                        }
                    }
                    .foregroundColor(.white)

                    Spacer()
                    
                    Text(course.title)
                        .foregroundColor(.white) // Keep white on gradient for readability
                        .font(.title3.bold())
                    
                    Text(course.instructorName)
                        .foregroundColor(.white.opacity(0.8))
                        .font(.caption)
                }
                .padding()
            }

            HStack(spacing: 20) {
                infoItem(course.duration, "clock")
                infoItem(course.level, "chart.bar")
                infoItem(course.category, "tag")
            }
            .padding(.horizontal, 5)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(24)
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }

    func infoItem(_ text: String, _ icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
            Text(text)
                .font(.caption)
        }
        .foregroundColor(themeManager.colors.textMuted)
    }
}

// MARK: - All Courses Section
extension NewCoursesSearchView {
    var allCoursesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("All Results")
                .foregroundColor(themeManager.colors.textPrimary)
                .font(.headline)

            if viewModel.otherCourses.isEmpty && viewModel.topMatch == nil {
                noResultsView
            } else {
                VStack(spacing: 12) {
                    ForEach(viewModel.otherCourses) { course in
                        NavigationLink(destination: CourseDetailView(course: course).environmentObject(themeManager)) {
                            courseRow(course: course)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    var noResultsView: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 40)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(themeManager.colors.textMuted.opacity(0.5))
            
            Text("No courses found")
                .foregroundColor(themeManager.colors.textPrimary)
                .font(.headline)
            
            Text("Try searching with different keywords like 'Python' or 'UX Design'")
                .foregroundColor(themeManager.colors.textSecondary)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button("Clear Search") {
                viewModel.clearSearch()
            }
            .foregroundColor(themeManager.colors.accentBlue)
            .padding(.top, 8)
            
            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity)
    }

    func courseRow(course: CourseModel) -> some View {
        HStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(themeManager.colors.accentBlue.opacity(0.15))
                    .frame(width: 80, height: 80)
                
                Image(systemName: "book.closed.fill")
                    .foregroundColor(themeManager.colors.accentBlue.opacity(0.6))
                    .font(.title2)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(course.title)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .font(.subheadline.bold())
                    .lineLimit(2)

                Text(course.instructorName)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .font(.caption)

                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundColor(themeManager.colors.statusWarning)
                            .font(.system(size: 10))
                        Text("\(String(format: "%.1f", course.rating)) (\(course.review_count ?? 0))")
                    }
                    
                    Text("•")
                    Text(course.level)
                    Text("•")
                    Text(course.duration)
                }
                .font(.system(size: 10))
                .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(themeManager.colors.textMuted.opacity(0.5))
                .font(.caption)
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
}

// MARK: - Preview
#Preview {
    NavigationView {
        NewCoursesSearchView()
    }
}

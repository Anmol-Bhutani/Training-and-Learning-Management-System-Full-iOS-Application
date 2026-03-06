
import SwiftUI

@MainActor
struct ModulesView: View {
    @StateObject private var viewModel: ModulesViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedModuleForEdit: ModuleModel?
    @State private var showingCreateModule = false
    @State private var isEditing = false
    @State private var showCourseNameInHeader = false
    
    init(course: CourseModel) {
        _viewModel = StateObject(wrappedValue: ModulesViewModel(course: course))
    }
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 0) {
                navigationHeader
                
                List {
                    Section {
                        VStack(spacing: 24) {
                            courseHeaderSection
                                .background(
                                    GeometryReader { geo in
                                        Color.clear
                                            .preference(
                                                key: ScrollOffsetPreferenceKey.self,
                                                value: geo.frame(in: .named("scroll")).maxY
                                            )
                                    }
                                )
                            statsRow
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    }
                    
                    Section(header:
                        Text("TABLE OF CONTENT")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(themeManager.colors.textSecondary)
                            .tracking(2)
                            .padding(.top, 10)
                            .padding(.bottom, 10)
                            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 0))
                    ) {
                        ForEach(viewModel.modules) { module in
                            ZStack {
                                NavigationLink(destination: LessonsView(moduleTitle: module.title, moduleId: module.id, courseId: viewModel.course.id)) {
                                    EmptyView()
                                }
                                .opacity(0)
                                
                                ModuleRowView(module: module)
                                    .padding(.vertical, 4)
                            }
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    viewModel.deleteModule(id: module.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                
                                Button {
                                    selectedModuleForEdit = module
                                    showingCreateModule = true
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(themeManager.colors.accentBlue)
                            }
                        }
                        .onMove(perform: viewModel.moveModule)
                        .onDelete(perform: viewModel.deleteModule)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(themeManager.colors.background)
                .coordinateSpace(name: "scroll")
                .onPreferenceChange(ScrollOffsetPreferenceKey.self) { value in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        // If the bottom of the header section (maxY) is above the navigation header (~60pts), 
                        // show the course name. 
                        showCourseNameInHeader = value < 60
                    }
                }
                .environment(\.editMode, .constant(isEditing ? .active : .inactive))
                .animation(.default, value: isEditing)
                
                addModuleButton
            }
            .onAppear {
                print("🐛 ModulesView: onAppear")
                Task {
                    await viewModel.loadModules()
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .navigationBarHidden(true)
        .sheet(isPresented: $showingCreateModule) {
            CreateModuleView(module: selectedModuleForEdit) { title, objective, status in
                if let editingModule = selectedModuleForEdit {
                    viewModel.updateModule(id: editingModule.id, title: title, objective: objective, status: status)
                } else {
                    viewModel.addModule(title: title, objective: objective, status: status)
                }
                selectedModuleForEdit = nil
            }
            .id(selectedModuleForEdit?.id ?? UUID())
            .environmentObject(themeManager)
            .presentationDetents([.fraction(0.85)])
            .presentationCornerRadius(30)
            .presentationDragIndicator(.visible)
            .onDisappear {
                if !showingCreateModule {
                    selectedModuleForEdit = nil
                }
            }
        }

        .alert(isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { _ in viewModel.errorMessage = nil }
        )) {
            Alert(
                title: Text("Error"),
                message: Text(viewModel.errorMessage ?? "Unknown error"),
                dismissButton: .default(Text("OK"))
            )
        }
        .alert(isPresented: $viewModel.showSuccessAlert) {
            Alert(
                title: Text("Success"),
                message: Text(viewModel.successMessage),
                dismissButton: .default(Text("OK"))
            )
        }
    }
    
    private var navigationHeader: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Text(showCourseNameInHeader ? viewModel.course.title : "Course Structure")
                .font(.headline)
                .foregroundColor(themeManager.colors.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: UIScreen.main.bounds.width * 0.6) // Prevent overlapping with buttons
            
            Spacer()
            
            Button(isEditing ? "Done" : "Edit") {
                withAnimation {
                    isEditing.toggle()
                }
            }
            .font(.subheadline)
            .fontWeight(.bold)
            .foregroundColor(themeManager.colors.accentBlue)
        }
        .padding()
        .background(themeManager.colors.background)
    }
    
    private var courseHeaderSection: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(GradientGenerator.gradientForCourse(viewModel.course.id))
                    .frame(width: 80, height: 80)
                
                Text(String(viewModel.course.title.prefix(1)))
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(viewModel.course.status.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(themeManager.colors.statusSuccess)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(themeManager.colors.statusSuccess.opacity(0.2))
                        .cornerRadius(4)
                }
                
                Text(viewModel.course.title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("Last updated today")
                    .font(.caption)
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
    }
    
    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(label: "MODULES", value: "\(viewModel.totalModules)")
            statCard(label: "LESSONS", value: "\(viewModel.totalLessons)")
            statCard(label: "DURATION", value: viewModel.totalDuration)
        }
        .padding(.horizontal, 20)
    }
    
    private func statCard(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(themeManager.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(themeManager.colors.inputBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
    }
    
    private var addModuleButton: some View {
        VStack(spacing: 12) {
            Button(action: {
                showingCreateModule = true
            }) {
                HStack {
                    Image(systemName: "plus")
                    Text("Add New Module")
                }
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(themeManager.colors.accentBlue)
                .cornerRadius(16)
            }
            
            if viewModel.course.status != "pending" && viewModel.course.status != "active" {
                Button(action: {
                    withAnimation {
                        viewModel.submitCourseForReview()
                    }
                }) {
                    Text("Submit for Review")
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.colors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                }
            }
        }
        .padding(20)
        .background(themeManager.colors.background.opacity(0.9))
    }
}

// MARK: - PreferenceKey for Scroll Tracking
struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}


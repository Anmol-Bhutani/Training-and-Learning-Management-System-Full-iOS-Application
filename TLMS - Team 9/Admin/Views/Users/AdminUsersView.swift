import SwiftUI

/// Admin Users View - List and manage all users
struct AdminUsersView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = AdminUsersViewModel()
    @State private var searchText = ""
    @State private var selectedFilter = 0
    @State private var showAddUserSheet = false

    var filteredUsers: [AdminUserModel] {
        // 1. Filter by role
        let roleFiltered: [AdminUserModel]
        if selectedFilter == 1 {
            roleFiltered = viewModel.users.filter { $0.role == "educator" }
        } else if selectedFilter == 2 {
            roleFiltered = viewModel.users.filter { $0.role == "learner" }
        } else if selectedFilter == 3 {
            roleFiltered = viewModel.users.filter { $0.role == "admin" }
        } else {
            roleFiltered = viewModel.users
        }

        // 2. Filter by region
        let regionFiltered: [AdminUserModel]
        if viewModel.selectedRegion == "All" {
            regionFiltered = roleFiltered
        } else {
            regionFiltered = roleFiltered.filter { $0.region == viewModel.selectedRegion }
        }

        // 3. Filter by search text
        if searchText.isEmpty {
            return regionFiltered
        } else {
            return regionFiltered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Header with Search and Filter
                    VStack(spacing: 16) {
                        Picker("Filter", selection: $selectedFilter) {
                            Text("All").tag(0)
                            Text("Educators").tag(1)
                            Text("Learners").tag(2)
                            Text("Admins").tag(3)
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)

                        // Region Filter
                        if viewModel.allRegions.count > 1 {
                            HStack {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundColor(themeManager.colors.textSecondary)
                                
                                Text("Region:")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundColor(themeManager.colors.textSecondary)
                                
                                Picker("Region", selection: $viewModel.selectedRegion) {
                                    ForEach(viewModel.allRegions, id: \.self) { region in
                                        Text(region).tag(region)
                                    }
                                }
                                .pickerStyle(MenuPickerStyle())
                                .accentColor(themeManager.colors.accentBlue)
                                
                                Spacer()
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(.vertical, 12)
                    .background(Color.clear)

                    // User List
                    if viewModel.isLoading {
                        VStack {
                            Spacer()
                            ProgressView("Loading users...")
                                .tint(themeManager.colors.accentBlue)
                                .foregroundColor(themeManager.colors.textSecondary)
                            Spacer()
                        }
                    } else if filteredUsers.isEmpty {
                        EmptyStateView(
                            icon: "person.slash.fill",
                            title: "No Users Found",
                            message: searchText.isEmpty ? "There are no users in this category yet." : "No users match your search '\(searchText)'."
                        )
                        .environmentObject(themeManager)
                        Spacer()
                    } else {
                        List {
                            ForEach(filteredUsers) { user in
                                NavigationLink(destination: AdminUserDetailView(user: user, viewModel: viewModel).environmentObject(themeManager)) {
                                    UserRow(name: user.name, role: user.role, isActive: user.isActive)
                                        .environmentObject(themeManager)
                                }
                                .listRowBackground(themeManager.colors.cardBackground)
                                .listRowSeparator(.hidden)
                            }
                        }
                        .listStyle(InsetGroupedListStyle())
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                    }
                }
            }
            .navigationTitle("Manage Users")
            .toolbar(.visible, for: .tabBar)
            .searchable(text: $searchText, prompt: "Search users...")
            .toolbar {
                Button(action: {
                    showAddUserSheet = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(themeManager.colors.accentBlue)
                }
            }
            .sheet(isPresented: $showAddUserSheet) {
                AdminAddUserView(onUserAdded: {
                    Task {
                        await viewModel.fetchUsers()
                    }
                })
                .environmentObject(themeManager)
            }
            .onAppear {
                print("👥 AdminUsersView: Users screen appeared")
                Task {
                    await viewModel.fetchUsers()
                }
            }
        }
    }
}

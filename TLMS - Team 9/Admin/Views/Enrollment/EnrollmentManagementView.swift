import SwiftUI

struct EnrollmentManagementView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = EnrollmentManagementViewModel()
    
    var body: some View {
        ZStack {
            themeManager.colors.background
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(themeManager.colors.textSecondary)
                    TextField("", text: $viewModel.searchText, prompt: Text("Search by learner or course").foregroundColor(themeManager.colors.textMuted))
                        .foregroundColor(themeManager.colors.textPrimary)
                }
                .padding(14)
                .background(themeManager.colors.cardBackground)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(themeManager.colors.borderColor, lineWidth: 1)
                )
                .padding(.horizontal)
                .padding(.top)
                
                // Filter pickers (Native Segmented Style)
                Picker("Status", selection: $viewModel.selectedStatus) {
                    Text("All").tag(nil as EnrollmentStatus?)
                    Text("Active").tag(EnrollmentStatus.active as EnrollmentStatus?)
                    Text("Pending").tag(EnrollmentStatus.pending as EnrollmentStatus?)
                    Text("Rejected").tag(EnrollmentStatus.rejected as EnrollmentStatus?)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                
                // Enrollment list
                if viewModel.isLoading {
                    VStack(spacing: 16) {
                        Spacer()
                        ProgressView()
                            .scaleEffect(1.2)
                            .tint(themeManager.colors.accentBlue)
                        Text("Loading Requests...")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundColor(themeManager.colors.textSecondary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            if viewModel.filteredInstituteRequests.isEmpty {
                                EmptyStateView(
                                    icon: "building.2.fill",
                                    title: "No Requests",
                                    message: "We couldn't find any enrollment requests matching your criteria."
                                )
                                .environmentObject(themeManager)
                                .padding(.top, 40)
                            } else {
                                ForEach(viewModel.filteredInstituteRequests) { request in
                                    if request.status.lowercased() == "pending" {
                                        InstituteRequestCard(
                                            request: request,
                                            onApprove: { viewModel.approveInstituteRequest(request) },
                                            onReject: { viewModel.rejectInstituteRequest(request) }
                                        )
                                        .environmentObject(themeManager)
                                    } else {
                                        // Approved or Rejected read-only view
                                        HStack(spacing: 16) {
                                            let isApproved = request.status.lowercased() == "approved"
                                            let statusColor = isApproved ? themeManager.colors.statusSuccess : themeManager.colors.statusDanger
                                            let statusIcon = isApproved ? "checkmark.circle.fill" : "xmark.circle.fill"
                                            
                                            Image(systemName: statusIcon)
                                                .font(.system(size: 20))
                                                .foregroundColor(statusColor)
                                                .frame(width: 48, height: 48)
                                                .background(statusColor.opacity(0.12))
                                                .cornerRadius(12)
                                            
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(request.learner_name ?? "Unknown Learner")
                                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                                    .foregroundColor(themeManager.colors.textPrimary)
                                                Text(request.course_title ?? "Unknown Course")
                                                    .font(.system(.caption, design: .rounded))
                                                    .foregroundColor(themeManager.colors.textSecondary)
                                            }
                                            
                                            Spacer()
                                            
                                            Text(request.status.capitalized)
                                                .font(.system(.caption2, design: .rounded).weight(.bold))
                                                .foregroundColor(statusColor)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(statusColor.opacity(0.1))
                                                .cornerRadius(6)
                                        }
                                        .padding(14)
                                        .background(themeManager.colors.cardBackground)
                                        .cornerRadius(16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                                        )
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                    .refreshable {
                        await viewModel.refreshAll()
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Enrollment Management")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            Task {
                await viewModel.fetchInstituteRequests()
            }
        }
    }
}

// MARK: - Subviews

struct EnrollmentCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let enrollment: Enrollment
    
    var statusColor: Color {
        switch enrollment.status {
        case .active, .approved: return themeManager.colors.statusSuccess
        case .suspended, .pending: return themeManager.colors.statusWarning
        default: return themeManager.colors.textMuted
        }
    }
    
    var statusIcon: String {
        switch enrollment.status {
        case .active, .approved: return "checkmark.circle.fill"
        case .pending: return "clock.fill"
        case .suspended: return "pause.circle.fill"
        default: return "questionmark.circle.fill"
        }
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Status Icon (Dashboard Style)
            Image(systemName: statusIcon)
                .font(.system(size: 20))
                .foregroundColor(statusColor)
                .frame(width: 48, height: 48)
                .background(statusColor.opacity(0.12))
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(enrollment.learnerName)
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(themeManager.colors.textPrimary)
                Text(enrollment.courseName)
                    .font(.system(.caption, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
            
            Text(enrollment.status.rawValue)
                .font(.system(.caption2, design: .rounded).weight(.bold))
                .foregroundColor(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.1))
                .cornerRadius(6)
        }
        .padding(14)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.borderColor, lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// MARK: - Institute Request Card

struct InstituteRequestCard: View {
    @EnvironmentObject var themeManager: ThemeManager
    let request: InstituteEnrollmentRequest
    let onApprove: () -> Void
    let onReject: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // Institute icon
                Image(systemName: "building.2.fill")
                    .font(.system(size: 18))
                    .foregroundColor(themeManager.colors.statusWarning)
                    .frame(width: 44, height: 44)
                    .background(themeManager.colors.statusWarning.opacity(0.12))
                    .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.learner_name ?? "Unknown Learner")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    Text(request.course_title ?? "Unknown Course")
                        .font(.system(.caption, design: .rounded))
                        .foregroundColor(themeManager.colors.textSecondary)
                    if let requestedAt = request.requested_at {
                        Text("Requested \(requestedAt, style: .relative) ago")
                            .font(.system(.caption2, design: .rounded))
                            .foregroundColor(themeManager.colors.textMuted)
                    }
                }
                
                Spacer()
            }
            
            // Action buttons
            HStack(spacing: 12) {
                Button {
                    onReject()
                } label: {
                    Text("Reject")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(themeManager.colors.statusDanger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(themeManager.colors.statusDanger.opacity(0.1))
                        .cornerRadius(10)
                }
                
                Button {
                    onApprove()
                } label: {
                    Text("Approve")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(themeManager.colors.statusSuccess)
                        .cornerRadius(10)
                }
            }
        }
        .padding(14)
        .background(themeManager.colors.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(themeManager.colors.statusWarning.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// MARK: - Previews

struct EnrollmentManagementView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            EnrollmentManagementView()
        }
    }
}

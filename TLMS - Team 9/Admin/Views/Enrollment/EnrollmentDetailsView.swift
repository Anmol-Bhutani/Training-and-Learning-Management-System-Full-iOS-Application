import SwiftUI
import Supabase

struct EnrollmentDetailsView: View {
    @ObservedObject var viewModel: EnrollmentManagementViewModel
    let enrollment: Enrollment
    @Environment(\.presentationMode) var presentationMode
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    // Review state
    @State private var learnerReview: LearnerReviewInfo? = nil
    @State private var isLoadingReview = true
    
    private let client = SupabaseService.shared.client
    
    var body: some View {
        ZStack {
            AppColors.primaryGradient
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    // Info Card
                    VStack(alignment: .leading, spacing: 16) {
                        DetailRow(title: "Learner Name", value: enrollment.learnerName)
                        DetailRow(title: "Course Name", value: enrollment.courseName)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Status")
                                .font(.system(.caption, design: .rounded))
                                .foregroundColor(AppColors.textSecondary)
                            Text(enrollment.status.rawValue)
                                .font(.system(.body, design: .rounded).weight(.semibold))
                                .foregroundColor(statusColor(enrollment.status))
                        }
                    }
                    .padding(20)
                    .background(AppColors.cardBackground)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppColors.borderColor, lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .padding(.top)
                    
                    // MARK: - Learner Review Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Learner Review")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        if isLoadingReview {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .tint(AppColors.textSecondary)
                                Spacer()
                            }
                            .padding(.vertical, 20)
                        } else if let review = learnerReview {
                            VStack(alignment: .leading, spacing: 12) {
                                // Star Rating
                                HStack(spacing: 4) {
                                    ForEach(1...5, id: \.self) { star in
                                        Image(systemName: star <= review.rating ? "star.fill" : "star")
                                            .foregroundColor(star <= review.rating ? .yellow : AppColors.textMuted)
                                            .font(.system(size: 18))
                                    }
                                    
                                    Text("(\(review.rating)/5)")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundColor(AppColors.textSecondary)
                                        .padding(.leading, 8)
                                }
                                
                                // Review Text
                                if let reviewText = review.reviewText, !reviewText.isEmpty {
                                    Text(reviewText)
                                        .font(.system(.body, design: .rounded))
                                        .foregroundColor(AppColors.textPrimary)
                                        .lineSpacing(4)
                                } else {
                                    Text("No written feedback provided.")
                                        .font(.system(.body, design: .rounded))
                                        .foregroundColor(AppColors.textMuted)
                                        .italic()
                                }
                                
                                // Review Date
                                if let date = review.createdAt {
                                    Text("Submitted on \(date.formatted(date: .abbreviated, time: .omitted))")
                                        .font(.system(.caption, design: .rounded))
                                        .foregroundColor(AppColors.textMuted)
                                }
                            }
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "star.slash")
                                    .font(.system(size: 32))
                                    .foregroundColor(AppColors.textMuted.opacity(0.5))
                                
                                Text("No review submitted yet")
                                    .font(.system(.subheadline, design: .rounded))
                                    .foregroundColor(AppColors.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        }
                    }
                    .padding(20)
                    .background(AppColors.cardBackground)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppColors.borderColor, lineWidth: 1)
                    )
                    .padding(.horizontal)
                    
                    // Action Buttons
                    VStack(spacing: 16) {
                        if enrollment.status == .pending {
                            ActionButton(title: "Activate", color: AppColors.statusSuccess) {
                                viewModel.approveEnrollment(enrollment)
                                dismissWithAlert("Enrollment activated.")
                            }
                            
                            ActionButton(title: "Reject", color: AppColors.statusDanger, outline: true) {
                                viewModel.rejectEnrollment(enrollment)
                                dismissWithAlert("Enrollment rejected.")
                            }
                        } else if enrollment.status == .active {
                            ActionButton(title: "Suspend", color: Color.orange, outline: true) {
                                viewModel.suspendEnrollment(enrollment)
                                dismissWithAlert("Enrollment suspended.")
                            }
                        } else if enrollment.status == .suspended {
                            ActionButton(title: "Activate", color: AppColors.statusSuccess) {
                                viewModel.activateEnrollment(enrollment)
                                dismissWithAlert("Enrollment activated.")
                            }
                        }
                        
                        // Delete button available for all established enrollments
                        if enrollment.status != .pending {
                            ActionButton(title: "Delete", color: AppColors.statusDanger, outline: false) {
                                viewModel.removeEnrollment(enrollment)
                                dismissWithAlert("Enrollment deleted.")
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    Spacer(minLength: 50)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Request Details")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .foregroundColor(AppColors.textPrimary)
            }
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Confirmed"), message: Text(alertMessage), dismissButton: .default(Text("OK")) {
                presentationMode.wrappedValue.dismiss()
            })
        }
        .task {
            await fetchLearnerReview()
        }
    }
    
    // MARK: - Fetch Learner Review
    private func fetchLearnerReview() async {
        isLoadingReview = true
        
        do {
            struct ReviewResponse: Decodable {
                let rating: Int
                let review_text: String?
                let created_at: Date?
            }
            
            let reviews: [ReviewResponse] = try await client
                .from("course_reviews")
                .select("rating, review_text, created_at")
                .eq("user_id", value: enrollment.learnerId)
                .eq("course_id", value: enrollment.courseId)
                .limit(1)
                .execute()
                .value
            
            await MainActor.run {
                if let review = reviews.first {
                    self.learnerReview = LearnerReviewInfo(
                        rating: review.rating,
                        reviewText: review.review_text,
                        createdAt: review.created_at
                    )
                } else {
                    self.learnerReview = nil
                }
                self.isLoadingReview = false
            }
        } catch {
            print("⚠️ EnrollmentDetailsView: Failed to fetch learner review: \(error)")
            await MainActor.run {
                self.learnerReview = nil
                self.isLoadingReview = false
            }
        }
    }
    
    private func statusColor(_ status: EnrollmentStatus) -> Color {
        switch status {
        case .active, .approved: return AppColors.statusSuccess
        case .pending: return AppColors.statusWarning
        case .rejected: return AppColors.statusDanger
        case .suspended: return Color.orange
        default: return AppColors.textSecondary
        }
    }
    
    private func dismissWithAlert(_ message: String) {
        alertMessage = message
        showAlert = true
    }
}

// MARK: - Learner Review Model
struct LearnerReviewInfo {
    let rating: Int
    let reviewText: String?
    let createdAt: Date?
}

// MARK: - Subviews

struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(.caption, design: .rounded))
                .foregroundColor(AppColors.textSecondary)
            Text(value)
                .font(.system(.body, design: .rounded).weight(.medium))
                .foregroundColor(AppColors.textPrimary)
            Divider()
                .background(AppColors.borderColor)
        }
    }
}

struct ActionButton: View {
    let title: String
    let color: Color
    var outline: Bool = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.body, design: .rounded).weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(outline ? AppColors.inputBackground.opacity(0.8) : color)
                .foregroundColor(outline ? color : .white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color, lineWidth: outline ? 1.5 : 0)
                )
        }
    }
}

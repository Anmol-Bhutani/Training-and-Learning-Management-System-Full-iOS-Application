

import SwiftUI
import Supabase

struct CourseDetailView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let course: CourseModel
    
    @State private var showFullDescription = false
    @State private var showEnrollSheet = false
    @State private var navigateToLesson = false
    @State private var navigateToCurriculum = false
    @State private var isEnrolling = false
    @State private var isAlreadyEnrolled = false
    @State private var showInstructorProfile = false
    @State private var showStatusAlert = false
    @State private var alertMessage = ""
    
    // Dynamic stats to reflect real-time reviews
    @State private var dynamicRating: Double = 0.0
    @State private var dynamicReviewCount: Int = 0
    @State private var dynamicInstructorName: String = ""
    @State private var reviews: [CourseReviewData] = []
    @State private var isLoadingReviews = false
    @State private var ratingDistribution: [Int: Int] = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
    
    // Institute enrollment states
    @State private var showEnrollmentOptions = false
    @State private var instituteRequestStatus: InstituteRequestStatus? = nil
    @State private var isRequestingInstitute = false
    
    // MARK: - Computed Properties for Bottom Bar
    private var bottomBarLabelText: String {
        if isAlreadyEnrolled {
            return "YOUR PROGRESS"
        } else if instituteRequestStatus == .pending {
            return "ENROLLMENT STATUS"
        } else {
            return "TOTAL PRICE"
        }
    }
    
    private var bottomBarStatusText: String {
        if isAlreadyEnrolled {
            return "Active"
        } else if instituteRequestStatus == .pending {
            return "Pending Approval"
        } else if instituteRequestStatus == .rejected {
            return "Rejected"
        } else {
            return "FREE"
        }
    }
    
    private var bottomBarStatusColor: Color {
        if isAlreadyEnrolled {
            return themeManager.colors.statusSuccess
        } else if instituteRequestStatus == .pending {
            return themeManager.colors.statusWarning
        } else if instituteRequestStatus == .rejected {
            return themeManager.colors.statusDanger
        } else {
            return themeManager.colors.textPrimary
        }
    }
    
    private var enrollButtonText: String {
        if isAlreadyEnrolled {
            return "Resume Learning"
        } else if instituteRequestStatus == .pending {
            return "Pending Approval"
        } else if instituteRequestStatus == .rejected {
            return "Request Rejected"
        } else {
            return "Enroll Now"
        }
    }
    
    private var enrollButtonIcon: String {
        if isAlreadyEnrolled {
            return "arrow.right"
        } else if instituteRequestStatus == .pending {
            return "clock"
        } else if instituteRequestStatus == .rejected {
            return "xmark.circle"
        } else {
            return "arrow.right"
        }
    }
    
    private var enrollButtonColor: Color {
        if isAlreadyEnrolled {
            return themeManager.colors.statusSuccess
        } else if instituteRequestStatus == .pending {
            return themeManager.colors.statusWarning
        } else if instituteRequestStatus == .rejected {
            return themeManager.colors.statusDanger
        } else {
            return themeManager.colors.accentBlue
        }
    }
    
    @Environment(\.dismiss) private var dismiss
    private let client = SupabaseService.shared.client
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    
                    // MARK: - Hero
                    ZStack {
                        if let thumb = course.thumbnail_url, !thumb.isEmpty {
                            AsyncImage(url: URL(string: thumb)) { img in
                                img.resizable().scaledToFill()
                            } placeholder: {
                                themeManager.colors.cardBackground
                            }
                            .frame(height: 260)
                            .clipped()
                        } else {
                            Rectangle()
                                .fill(LinearGradient(colors: [themeManager.colors.accentBlue.opacity(0.3), .black], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(height: 260)
                        }
                        
                        LinearGradient(
                            colors: [.black.opacity(0.85), .clear],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                        
                        Image(systemName: "play.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white)
                            .frame(width: 64, height: 64)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    
                    VStack(alignment: .leading, spacing: 22) {
                        
                        // MARK: - Tags
                        HStack(spacing: 10) {
                            tag(course.category.uppercased(), themeManager.colors.accentBlue, filled: true)
                            if isAlreadyEnrolled {
                                tag("ENROLLED", themeManager.colors.statusSuccess, filled: false)
                            } else if course.rating >= 4.8 {
                                tag("BESTSELLER", themeManager.colors.statusWarning, filled: false)
                            }
                        }
                        
                        Text(course.title)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(themeManager.colors.textPrimary)
                        
                        // MARK: - Instructor (Tappable)
                        Button {
                            showInstructorProfile = true
                        } label: {
                            HStack {
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(themeManager.colors.accentBlue.opacity(0.3))
                                        .frame(width: 46, height: 46)
                                        .overlay(
                                            Text(String((dynamicInstructorName.isEmpty ? course.instructorName : dynamicInstructorName).prefix(1)))
                                                .foregroundColor(.white)
                                                .bold()
                                        )
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(dynamicInstructorName.isEmpty ? course.instructorName : dynamicInstructorName)
                                            .bold()
                                            .foregroundColor(themeManager.colors.textPrimary)
                                        
                                        Text("Course Instructor")
                                            .font(.caption)
                                            .foregroundColor(themeManager.colors.textSecondary)
                                    }
                                }
                                
                                Spacer()
                                
                                VStack(alignment: .trailing) {
                                    HStack(spacing: 4) {
                                        Text(String(format: "%.1f", dynamicRating)).bold().foregroundColor(themeManager.colors.textPrimary)
                                        Image(systemName: "star.fill").foregroundColor(.yellow)
                                    }
                                    Text(dynamicReviewCount > 0 ? "\(dynamicReviewCount) reviews" : "No reviews yet")
                                        .font(.caption)
                                        .foregroundColor(themeManager.colors.textSecondary)
                                }
                                
                                Image(systemName: "chevron.right")
                                    .foregroundColor(themeManager.colors.textMuted)
                                    .font(.caption)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        // MARK: - Meta
                        HStack {
                            metaItem("clock", course.duration, "Duration")
                            Divider().background(themeManager.colors.textMuted.opacity(0.3))
                            metaItem("chart.bar", course.level, "Level")
                            Divider().background(themeManager.colors.textMuted.opacity(0.3))
                            metaItem("checkmark.seal", "Included", "Certificate")
                        }
                        .padding()
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(22)
                        
                        // MARK: - About
                        VStack(alignment: .leading, spacing: 10) {
                            Text("About this Course")
                                .foregroundColor(themeManager.colors.textPrimary)
                                .font(.headline)
                            
                            Text(course.description ?? "Explore this comprehensive course and master the skills required to excel in this field.")
                                .foregroundColor(themeManager.colors.textSecondary)
                                .lineLimit(showFullDescription ? nil : 3)
                            
                            Button(showFullDescription ? "Read less" : "Read more") {
                                withAnimation { showFullDescription.toggle() }
                            }
                            .foregroundColor(themeManager.colors.accentBlue)
                        }
                        
                        // MARK: - Curriculum
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Curriculum")
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textPrimary)
                            
                            Button {
                                navigateToLesson = true
                            } label: {
                                lesson("01: Introduction",
                                       "10 mins • Free Preview",
                                       unlocked: true)
                            }
                            
                            lesson("02: Fundamental Concepts", "45 mins", unlocked: !isAlreadyEnrolled ? false : true)
                            lesson("03: Advanced Techniques", "55 mins", unlocked: !isAlreadyEnrolled ? false : true)
                        }

                        // MARK: - Reviews
                        VStack(alignment: .leading, spacing: 20) {
                            Text("Learner Reviews")
                                .font(.headline)
                                .foregroundColor(themeManager.colors.textPrimary)
                            
                            if isLoadingReviews {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                        .tint(themeManager.colors.accentBlue)
                                        .padding(.vertical, 20)
                                    Spacer()
                                }
                            } else {
                                // Rating Summary
                                HStack(spacing: 24) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(String(format: "%.1f", dynamicRating))
                                            .font(.system(size: 40, weight: .bold))
                                            .foregroundColor(themeManager.colors.textPrimary)
                                        
                                        HStack(spacing: 2) {
                                            ForEach(1...5, id: \.self) { star in
                                                Image(systemName: star <= Int(dynamicRating.rounded()) ? "star.fill" : "star")
                                                    .font(.caption2)
                                                    .foregroundColor(star <= Int(dynamicRating.rounded()) ? .yellow : themeManager.colors.textMuted)
                                            }
                                        }
                                        
                                        Text("\(dynamicReviewCount) reviews")
                                            .font(.caption)
                                            .foregroundColor(themeManager.colors.textSecondary)
                                    }
                                    
                                    VStack(spacing: 4) {
                                        ForEach([5, 4, 3, 2, 1], id: \.self) { star in
                                            let count = ratingDistribution[star] ?? 0
                                            let percentage = dynamicReviewCount > 0 ? CGFloat(count) / CGFloat(dynamicReviewCount) : 0
                                            reviewBar(star, percentage)
                                        }
                                    }
                                }
                                .padding()
                                .background(themeManager.colors.cardBackground)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(themeManager.colors.textMuted.opacity(0.1), lineWidth: 1))
                                
                                // Individual Reviews
                                if reviews.isEmpty {
                                    VStack(spacing: 12) {
                                        Image(systemName: "star.slash")
                                            .font(.system(size: 32))
                                            .foregroundColor(themeManager.colors.textMuted.opacity(0.5))
                                        Text("No reviews yet")
                                            .font(.subheadline)
                                            .foregroundColor(themeManager.colors.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 20)
                                } else {
                                    VStack(spacing: 16) {
                                        ForEach(reviews.prefix(3)) { review in
                                            reviewCard(review)
                                        }
                                        
                                        if reviews.count > 3 {
                                            Button("View all reviews") {
                                                // Handle view all
                                            }
                                            .font(.subheadline.bold())
                                            .foregroundColor(themeManager.colors.accentBlue)
                                            .frame(maxWidth: .infinity)
                                            .padding(.top, 4)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 140)
            }
            
            // MARK: - Bottom Bar
            VStack {
                Spacer()
                HStack {
                    VStack(alignment: .leading) {
                        Text(bottomBarLabelText)
                            .font(.caption.bold())
                            .foregroundColor(themeManager.colors.textSecondary)
                        
                        HStack {
                            Text(bottomBarStatusText)
                                .font(.title2.bold())
                                .foregroundColor(bottomBarStatusColor)
                            
                            if !isAlreadyEnrolled && instituteRequestStatus == nil {
                                Text("$129.00")
                                    .font(.subheadline)
                                    .foregroundColor(themeManager.colors.textMuted)
                                    .strikethrough()
                            }
                        }
                    }
                    
                    Spacer()
                    
                    Button {
                        handleEnrollButtonTap()
                    } label: {
                        HStack {
                            if isEnrolling || isRequestingInstitute {
                                ProgressView().tint(.white)
                            } else {
                                Text(enrollButtonText)
                                Image(systemName: enrollButtonIcon)
                            }
                        }
                        .foregroundColor(.white)
                        .frame(height: 54)
                        .frame(maxWidth: .infinity)
                        .background(enrollButtonColor)
                        .cornerRadius(32)
                    }
                    .disabled(isEnrolling || isRequestingInstitute || instituteRequestStatus == .pending)
                }
                .padding()
                .background(themeManager.colors.cardBackground)
            }
        }
        .confirmationDialog("Choose Enrollment Option", isPresented: $showEnrollmentOptions, titleVisibility: .visible) {
            Button("Enroll Directly") {
                enroll()
            }
            Button("Link with Institute") {
                requestInstituteEnrollment()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("How would you like to enroll in this course?")
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            checkEnrollment()
            checkCourseStatus()
            
            // Set initial dynamic values
            self.dynamicRating = course.rating
            self.dynamicReviewCount = course.review_count ?? 0
            self.dynamicInstructorName = course.instructorName
            
            // Initial fetch of latest stats
            fetchReviewStats()
            fetchInstructorData()
            
            // Register content for the assistant
            AssistantContentManager.shared.updateContent(
                title: course.title,
                content: course.description ?? "No description available for this course."
            )
        }
        .onDisappear {
            // Only clear if we are actually popping/dismissing, 
            // but in SwiftUI it's safer to clear on disappear if no other view is immediate.
            AssistantContentManager.shared.clearContent()
        }
        .alert("Course Restricted", isPresented: $showStatusAlert) {
            Button("Back", role: .cancel) {
                dismiss()
            }
        } message: {
            Text(alertMessage)
        }
        .navigationDestination(isPresented: $navigateToCurriculum) {
            CourseCurriculumView(
                courseId: course.id,
                courseTitle: course.title,
                currentProgress: 0,
                instructorName: course.instructorName
            )
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .padding(8)
                        .background(Circle().fill(themeManager.colors.cardBackground))
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                ShareLink(
                    item: "Check out this course: \(course.title)",
                    subject: Text(course.title),
                    message: Text("Highly rated \(course.category) course. Worth checking out!")
                ) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(themeManager.colors.textPrimary)
                        .padding(8)
                        .background(Circle().fill(themeManager.colors.cardBackground))
                }
            }
        }
        .fullScreenCover(isPresented: $showEnrollSheet) {
            EnrollmentSheetView(onStartLearning: {
                showEnrollSheet = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    navigateToLesson = true
                }
            })
            .background(BackgroundClearView())
        }
        .sheet(isPresented: $showInstructorProfile) {
            InstructorProfileView(
                instructorId: course.instructor_id,
                instructorName: dynamicInstructorName.isEmpty ? course.instructorName : dynamicInstructorName,
                title: "Course Instructor"
            )
        }
        .navigationDestination(isPresented: $navigateToLesson) {
            VideoLessonView(
                courseId: course.id,
                courseTitle: course.title,
                lesson: LessonModel(
                    courseId: course.id,
                    title: "Introduction to \(course.category)",
                    type: .video,
                    info: course.description ?? "Preview lesson for this course.",
                    subInfo: "Preview",
                    duration: "5 min"
                ),
                instructorName: course.instructorName,
                lessonIndex: 0,
                totalLessons: 1,
                isAlreadyCompleted: false,
                onMarkAsCompleted: { _, _ in
                    // Preview mode - no action needed
                },
                onNavigateToNext: nil,
                onNavigateToPrevious: nil
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ReviewSubmitted"))) { _ in
            print("🔔 CourseDetailView: Received review update notification")
            fetchReviewStats()
        }
    }
    
    // MARK: - Components
    func tag(_ text: String, _ color: Color, filled: Bool) -> some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(filled ? color : color.opacity(0.2))
            .foregroundColor(filled ? .white : color)
            .cornerRadius(20)
    }
    
    func reviewBar(_ star: Int, _ percentage: CGFloat) -> some View {
        HStack(spacing: 8) {
            Text("\(star)")
                .font(.system(.caption, design: .rounded))
                .foregroundColor(themeManager.colors.textSecondary)
                .frame(width: 8)
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(themeManager.colors.textMuted.opacity(0.1))
                    Capsule()
                        .fill(themeManager.colors.accentBlue)
                        .frame(width: geo.size.width * percentage)
                }
            }
            .frame(height: 4)
            
            Text("\(Int(percentage * 100))%")
                .font(.system(.caption2, design: .rounded))
                .foregroundColor(themeManager.colors.textMuted)
                .frame(width: 30, alignment: .trailing)
        }
    }
    
    func reviewCard(_ review: CourseReviewData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Circle()
                    .fill(themeManager.colors.accentBlue.opacity(0.1))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Text(String(review.learnerName.prefix(1)).uppercased())
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .foregroundColor(themeManager.colors.accentBlue)
                    )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.learnerName)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    HStack(spacing: 4) {
                        HStack(spacing: 2) {
                            ForEach(1...5, id: \.self) { star in
                                Image(systemName: star <= review.rating ? "star.fill" : "star")
                                    .font(.system(size: 8))
                                    .foregroundColor(star <= review.rating ? .yellow : themeManager.colors.textMuted)
                            }
                        }
                        
                        Text("•")
                            .font(.caption2)
                            .foregroundColor(themeManager.colors.textMuted)
                        
                        Text(review.formattedDate)
                            .font(.system(.caption2, design: .rounded))
                            .foregroundColor(themeManager.colors.textSecondary)
                    }
                }
                Spacer()
            }
            
            if let text = review.reviewText, !text.isEmpty {
                Text(text)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundColor(themeManager.colors.textSecondary)
                    .lineSpacing(2)
            }
        }
        .padding()
        .background(themeManager.colors.cardBackground.opacity(0.5))
        .cornerRadius(12)
    }
    
    func metaItem(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundColor(themeManager.colors.accentBlue)
            Text(title).bold().foregroundColor(themeManager.colors.textPrimary)
            Text(subtitle).font(.caption).foregroundColor(themeManager.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    func lesson(_ title: String, _ subtitle: String, unlocked: Bool) -> some View {
        HStack(spacing: 14) {
            Circle()
                .fill(unlocked ? themeManager.colors.accentBlue.opacity(0.2) : themeManager.colors.textMuted.opacity(0.08))
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: unlocked ? "play.fill" : "lock.fill")
                        .foregroundColor(unlocked ? themeManager.colors.accentBlue : themeManager.colors.textMuted)
                )
            
            VStack(alignment: .leading) {
                Text(title).bold().foregroundColor(themeManager.colors.textPrimary)
                Text(subtitle).font(.caption).foregroundColor(themeManager.colors.textSecondary)
            }
            
            Spacer()
        }
        .padding()
        .background(themeManager.colors.cardBackground)
        .cornerRadius(18)
    }
    
    // MARK: - Review Fetching
    private func fetchReviewStats() {
        Task {
            do {
                struct ReviewStat: Decodable {
                    let rating: Int
                }
                
                let stats: [ReviewStat] = try await client
                    .from("course_reviews")
                    .select("rating")
                    .eq("course_id", value: course.id)
                    .execute()
                    .value
                
                await MainActor.run {
                    if !stats.isEmpty {
                        let total = stats.reduce(0) { $0 + $1.rating }
                        self.dynamicRating = Double(total) / Double(stats.count)
                        self.dynamicReviewCount = stats.count
                        
                        // Calculate distribution
                        var dist: [Int: Int] = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
                        for s in stats {
                            dist[s.rating, default: 0] += 1
                        }
                        self.ratingDistribution = dist
                        
                        print("📊 CourseDetailView: Updated stats -> \(dynamicRating) (\(dynamicReviewCount) reviews)")
                    } else {
                        self.dynamicRating = course.rating
                        self.dynamicReviewCount = 0
                        self.ratingDistribution = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
                    }
                }
                
                // Also fetch individual reviews with comments
                await fetchReviews()
                
            } catch {
                print("⚠️ CourseDetailView: Failed to fetch review stats: \(error)")
            }
        }
    }
    
    private func fetchReviews() async {
        await MainActor.run { isLoadingReviews = true }
        
        do {
            struct ReviewResponse: Decodable {
                let id: UUID
                let rating: Int
                let review_text: String?
                let created_at: Date?
                let learnerprofiles: LearnerProfile?
                
                struct LearnerProfile: Decodable {
                    let full_name: String
                }
            }
            
            let data: [ReviewResponse] = try await client
                .from("course_reviews")
                .select("id, rating, review_text, created_at, learnerprofiles(full_name)")
                .eq("course_id", value: course.id)
                .order("created_at", ascending: false)
                .limit(10)
                .execute()
                .value
            
            await MainActor.run {
                self.reviews = data.map { item in
                    CourseReviewData(
                        id: item.id,
                        rating: item.rating,
                        review_text: item.review_text,
                        created_at: item.created_at,
                        learner_name: item.learnerprofiles?.full_name
                    )
                }
                self.isLoadingReviews = false
            }
        } catch {
            print("⚠️ CourseDetailView: Failed to fetch reviews: \(error)")
            await MainActor.run { isLoadingReviews = false }
        }
    }
    
    private func fetchInstructorData() {
        guard let instructorId = course.instructor_id else { return }
        
        Task {
            do {
                struct InstructorResponse: Decodable {
                    let first_name: String
                    let last_name: String?
                }
                
                let data: InstructorResponse = try await client
                    .from("learnerprofiles")
                    .select("first_name, last_name")
                    .eq("id", value: instructorId)
                    .single()
                    .execute()
                    .value
                
                await MainActor.run {
                    self.dynamicInstructorName = "\(data.first_name) \(data.last_name ?? "")"
                    print("✅ CourseDetailView: Fetched instructor name -> \(dynamicInstructorName)")
                }
            } catch {
                print("⚠️ CourseDetailView: Failed to fetch instructor name: \(error)")
            }
        }
    }
}


extension CourseDetailView {
    private func checkCourseStatus() {
        if course.status.lowercased() == "suspended" {
            alertMessage = "This particular course is suspended. You cannot access its content at this time."
            showStatusAlert = true
        } else if course.status.lowercased() == "archived" {
            alertMessage = "This particular course is archived. Learners will no longer have access."
            showStatusAlert = true
        }
    }
    
    private func checkEnrollment() {
        Task {
            do {
                let session = try await client.auth.session
                let userID = session.user.id
                
                let existing: [UUID] = try await client
                    .from("course_enrollments")
                    .select("id")
                    .eq("user_id", value: userID)
                    .eq("course_id", value: course.id)
                    .execute()
                    .value
                
                await MainActor.run {
                    self.isAlreadyEnrolled = !existing.isEmpty
                }
                
                // If not enrolled, check for pending institute request
                if existing.isEmpty {
                    await checkInstituteRequest()
                }
            } catch {
                print("⚠️ CourseDetail: Enrollment check failed")
            }
        }
    }
    
    // MARK: - Handle Enroll Button Tap
    private func handleEnrollButtonTap() {
        if isAlreadyEnrolled {
            navigateToCurriculum = true
        } else if instituteRequestStatus == .pending {
            // Do nothing, button is disabled
        } else if instituteRequestStatus == .rejected {
            // Allow retry - show options again
            showEnrollmentOptions = true
        } else {
            // Show enrollment options
            showEnrollmentOptions = true
        }
    }
    
    // MARK: - Check Institute Request
    private func checkInstituteRequest() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            struct RequestStatus: Decodable {
                let status: String
            }
            
            let requests: [RequestStatus] = try await client
                .from("institute_enrollment_requests")
                .select("status")
                .eq("user_id", value: userID)
                .eq("course_id", value: course.id)
                .execute()
                .value
            
            await MainActor.run {
                if let request = requests.first {
                    self.instituteRequestStatus = InstituteRequestStatus(rawValue: request.status.lowercased())
                    print("✅ CourseDetail: Found institute request with status: \(request.status)")
                } else {
                    self.instituteRequestStatus = nil
                }
            }
        } catch {
            print("⚠️ CourseDetail: Institute request check failed - \(error)")
        }
    }
    
    // MARK: - Request Institute Enrollment
    private func requestInstituteEnrollment() {
        isRequestingInstitute = true
        
        Task {
            do {
                let session = try await client.auth.session
                let userID = session.user.id
                
                struct InstituteRequestInsert: Encodable {
                    let user_id: UUID
                    let course_id: UUID
                    let status: String
                }
                
                let newRequest = InstituteRequestInsert(
                    user_id: userID,
                    course_id: course.id,
                    status: "pending"
                )
                
                try await client
                    .from("institute_enrollment_requests")
                    .insert(newRequest)
                    .execute()
                
                print("✅ CourseDetail: Institute enrollment request submitted for \(course.title)")
                
                // Create a notification for admins
                try await NotificationService.shared.createNotification(
                    title: "Institute Enrollment Request",
                    message: "A learner has requested institute enrollment for \"\(course.title)\".",
                    type: .enrollment,
                    referenceId: course.id
                )
                
                await MainActor.run {
                    self.isRequestingInstitute = false
                    self.instituteRequestStatus = .pending
                    
                    // Notify other views
                    NotificationCenter.default.post(name: Notification.Name("InstituteRequestSubmitted"), object: nil)
                }
            } catch {
                print("❌ CourseDetail: Institute enrollment request failed -> \(error)")
                await MainActor.run {
                    self.isRequestingInstitute = false
                }
            }
        }
    }
    
    private func enroll() {
        isEnrolling = true
        
        Task {
            do {
                let session = try await client.auth.session
                let userID = session.user.id
                
                struct EnrollmentInsert: Encodable {
                    let user_id: UUID
                    let course_id: UUID
                    let progress: Double
                }
                
                let newEnrollment = EnrollmentInsert(
                    user_id: userID,
                    course_id: course.id,
                    progress: 0.0
                )
                
                try await client
                    .from("course_enrollments")
                    .insert(newEnrollment)
                    .execute()
                
                print("✅ CourseDetail: Successfully enrolled in \(course.title)")
                
                // Create a notification for admins
                try await NotificationService.shared.createNotification(
                    title: "New Enrollment",
                    message: "A learner has enrolled in \"\(course.title)\".",
                    type: .enrollment,
                    referenceId: course.id
                )
                
                // Create quiz event automatically
                await createQuizEvent(for: course.id, userID: userID, courseTitle: course.title)
                
                DispatchQueue.main.async {
                    self.isEnrolling = false
                    self.isAlreadyEnrolled = true
                    self.showEnrollSheet = true
                    
                    // Notify other views to refresh
                    NotificationCenter.default.post(name: Notification.Name("CourseEnrolled"), object: nil)
                    NotificationCenter.default.post(name: Notification.Name("RefreshEvents"), object: nil)
                }
            } catch {
                print("❌ CourseDetail: Enrollment failed -> \(error)")
                DispatchQueue.main.async {
                    self.isEnrolling = false
                }
            }
        }
    }
    
    // MARK: - Quiz Event Creation
    private func createQuizEvent(for courseId: UUID, userID: UUID, courseTitle: String) async {
        do {
            struct QuizEvent: Encodable {
                let user_id: UUID
                let course_id: UUID
                let title: String
                let event_type: String
                let event_date: Date
                let time_label: String
            }
            
            // Schedule quiz 7 days after enrollment
            let quizDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
            
            let newQuiz = QuizEvent(
                user_id: userID,
                course_id: courseId,
                title: "\(courseTitle) - Quiz",
                event_type: "test",
                event_date: quizDate,
                time_label: "10:00 AM"
            )
            
            try await client
                .from("calendar_events")
                .insert(newQuiz)
                .execute()
            
            print("✅ Created quiz event for \(courseTitle) on \(quizDate.formatted())")
            
        } catch {
            print("⚠️ Failed to create quiz event: \(error)")
        }
    }
    
    
    
    // MARK: - iOS-Style Enrollment Success Popup
    struct EnrollmentSheetView: View {
        @EnvironmentObject var themeManager: ThemeManager
        @Environment(\.dismiss) private var dismiss
        var onStartLearning: () -> Void
        
        var body: some View {
            ZStack {
                // Blurred and dimmed background
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .blur(radius: 0.5)
                    .onTapGesture {
                        // Tap outside to dismiss
                        dismiss()
                    }
                
                // Success card (centered modal)
                VStack(spacing: 24) {
                    Spacer()
                    
                    VStack(spacing: 20) {
                        // Top Icon - Blue verified checkmark
                        ZStack {
                            Circle()
                                .fill(themeManager.colors.accentBlue)
                                .frame(width: 70, height: 70)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .shadow(color: Color.blue.opacity(0.3), radius: 12, x: 0, y: 6)
                        .padding(.top, 32)
                        
                        VStack(spacing: 8) {
                            // Title - "You're Enrolled"
                            Text("You're Enrolled")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.primary)
                                .multilineTextAlignment(.center)
                            
                            // Subtitle - "Start learning right away."
                            Text("Start learning right away.")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        
                        // Primary CTA Button - Start Learning
                        Button {
                            onStartLearning()
                        } label: {
                            Text("Start Learning")
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(themeManager.colors.accentBlue)
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                    }
                    .frame(maxWidth: 340)
                    .background(
                        RoundedRectangle(cornerRadius: 28)
                            .fill(.ultraThinMaterial)
                            .background(
                                RoundedRectangle(cornerRadius: 28)
                                    .fill(Color(UIColor.systemBackground))
                            )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                    
                    Spacer()
                }
                .padding(.horizontal, 32)
            }
            .transition(.opacity.combined(with: .scale(scale: 0.9)))
        }
    }
    
    // MARK: - Lesson Screen
    struct LessonIntroView: View {
        @EnvironmentObject var themeManager: ThemeManager
        var title: String = "Introduction to Course"
        
        var body: some View {
            ZStack {
                themeManager.colors.background
                    .ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 64))
                        .foregroundColor(themeManager.colors.accentBlue)
                    
                    Text(title)
                        .font(.title.bold())
                        .foregroundColor(themeManager.colors.textPrimary)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .navigationTitle("Lesson 01")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    // MARK: - Transparent Background Helper
    struct BackgroundClearView: UIViewRepresentable {
        func makeUIView(context: Context) -> UIView {
            let view = UIView()
            DispatchQueue.main.async {
                view.superview?.superview?.backgroundColor = .clear
            }
            return view
        }
        
        func updateUIView(_ uiView: UIView, context: Context) {}
    }
}

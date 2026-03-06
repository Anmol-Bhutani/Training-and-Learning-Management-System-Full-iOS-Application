
import Foundation
import Supabase
import Combine

extension Notification.Name {
    static let ReviewSubmitted = Notification.Name("ReviewSubmitted")
}

@MainActor
final class MyCoursesViewModel: ObservableObject {
    
    @Published var userName: String = "Learner"
    @Published var avatarUrl: String = ""
    @Published var enrollments: [JoinedEnrollment] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    
    // Computed props for stats
    var activeCount: Int {
        enrollments.filter { $0.progress < 100 }.count
    }
    
    var completedCount: Int {
        enrollments.filter { $0.progress >= 100 }.count
    }
    
    var averageCompletion: Int {
        guard !enrollments.isEmpty else { return 0 }
        let total = enrollments.reduce(0.0) { $0 + $1.progress }
        return Int(total / Double(enrollments.count))
    }
    
    // Model specific to this view's needs (Joined Data)
    struct JoinedEnrollment: Identifiable, Decodable {
        let id: UUID
        let progress: Double
        let remaining_time_label: String?
        let course_id: UUID
        let enrollment_date: Date?
        let new_courses: CourseInfo?
        
        struct CourseInfo: Decodable {
            let title: String
            let category: String
            let instructor_name_manual: String?
            let instructor_id: UUID?
            let duration: String?
            let thumbnail_url: String?
        }
        
        // Custom CodingKeys to handle created_at -> enrollment_date
        enum CodingKeys: String, CodingKey {
            case id
            case progress
            case remaining_time_label
            case course_id
            case enrollment_date = "created_at"
            case new_courses
        }
    }
    
    func fetchData() async {
        isLoading = true
        errorMessage = nil
        
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.fetchProfile() }
            group.addTask { await self.fetchEnrollments() }
        }
        
        isLoading = false
    }
    
    private func fetchProfile() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            struct UserProfile: Decodable {
                let first_name: String
                let avatar_url: String?
            }
            
            let profile: UserProfile = try await client
                .from("learnerprofiles")
                .select("first_name, avatar_url")
                .eq("id", value: userID)
                .single()
                .execute()
                .value
            
            self.userName = profile.first_name
            if let avatar = profile.avatar_url, !avatar.isEmpty {
                self.avatarUrl = avatar + "?t=\(Date().timeIntervalSince1970)"
            }
            
        } catch {
            print("⚠️ MyCoursesVM: Failed to fetch profile")
        }
    }
    
    private func fetchEnrollments() async {
        do {
            let session = try await client.auth.session
            let userID = session.user.id
            
            // Fetch enrollments with joined course data
            var enrollmentData: [JoinedEnrollment] = try await client
                .from("course_enrollments")
                .select("""
                    id,
                    progress,
                    course_id,
                    created_at,
                    new_courses!inner(
                        title,
                        category,
                        instructor_name_manual,
                        instructor_id,
                        duration,
                        thumbnail_url
                    )
                """)
                .eq("user_id", value: userID)
                .eq("new_courses.status", value: "active") // Only show active courses
                .order("created_at", ascending: false)
                .execute()
                .value
            
            // -------------------------------------------------------------
            // FIX: Fetch missing instructor names from learnerprofiles
            // -------------------------------------------------------------
            let missingInstructorIds = enrollmentData
                .compactMap { $0.new_courses }
                .filter { ($0.instructor_name_manual?.isEmpty ?? true) && $0.instructor_id != nil }
                .compactMap { $0.instructor_id }
            
            if !missingInstructorIds.isEmpty {
                let uniqueIds = Array(Set(missingInstructorIds))
                
                struct InstructorProfile: Decodable {
                    let id: UUID
                    let full_name: String?
                    let first_name: String?
                    let last_name: String?
                }
                
                do {
                    let profiles: [InstructorProfile] = try await client
                        .from("learnerprofiles")
                        .select("id, full_name, first_name, last_name")
                        .in("id", values: uniqueIds)
                        .execute()
                        .value
                    
                    var profileMap: [UUID: String] = [:]
                    for p in profiles {
                        if let name = p.full_name, !name.isEmpty {
                            profileMap[p.id] = name
                        } else {
                             let first = p.first_name ?? ""
                             let last = p.last_name ?? ""
                             let combined = "\(first) \(last)".trimmingCharacters(in: .whitespaces)
                             if !combined.isEmpty {
                                 profileMap[p.id] = combined
                             }
                        }
                    }
                    
                    // Update enrollmentData with fetched names
                    // Since JoinedEnrollment is immutable (let), we need to recreate objects or use a workaround.
                    // We can map to a new array.
                    enrollmentData = enrollmentData.map { item in
                        guard let info = item.new_courses,
                              (info.instructor_name_manual?.isEmpty ?? true),
                              let iId = info.instructor_id,
                              let fetchedName = profileMap[iId]
                        else {
                            return item
                        }
                        
                        // Create updated CourseInfo
                        let updatedInfo = JoinedEnrollment.CourseInfo(
                            title: info.title,
                            category: info.category,
                            instructor_name_manual: fetchedName, // Inject fetched name here
                            instructor_id: info.instructor_id,
                            duration: info.duration,
                            thumbnail_url: info.thumbnail_url
                        )
                        
                        return JoinedEnrollment(
                            id: item.id,
                            progress: item.progress,
                            remaining_time_label: item.remaining_time_label,
                            course_id: item.course_id,
                            enrollment_date: item.enrollment_date,
                            new_courses: updatedInfo
                        )
                    }
                    
                } catch {
                    print("⚠️ MyCoursesVM: Failed to fetch instructor profiles: \(error)")
                }
            }
            // -------------------------------------------------------------
            
            // Filter for unique courses (preventing duplicates if multiple enrollments exist)
            var uniqueEnrollments: [UUID: JoinedEnrollment] = [:]
            
            for enrollment in enrollmentData {
                if let existing = uniqueEnrollments[enrollment.course_id] {
                    // If duplicate found, keep the one with more progress
                    if enrollment.progress > existing.progress {
                        uniqueEnrollments[enrollment.course_id] = enrollment
                    }
                } else {
                    uniqueEnrollments[enrollment.course_id] = enrollment
                }
            }
            
            let filteredEnrollmentData = Array(uniqueEnrollments.values)
                .sorted(by: { $0.progress > $1.progress }) // Sort by progress or another criteria
            
            // Calculate remaining time for each enrollment
            var processedEnrollments: [JoinedEnrollment] = []
            for var enrollment in filteredEnrollmentData {
                // Calculate remaining time based on progress and duration
                if let duration = enrollment.new_courses?.duration, enrollment.progress < 100 {
                    let remainingTime = calculateRemainingTime(duration: duration, progress: enrollment.progress)
                    // Create new enrollment with calculated remaining time
                    let updated = JoinedEnrollment(
                        id: enrollment.id,
                        progress: enrollment.progress,
                        remaining_time_label: remainingTime,
                        course_id: enrollment.course_id,
                        enrollment_date: enrollment.enrollment_date,
                        new_courses: enrollment.new_courses
                    )
                    processedEnrollments.append(updated)
                } else {
                    processedEnrollments.append(enrollment)
                }
            }
            
            self.enrollments = processedEnrollments
            print("✅ MyCoursesVM: Loaded \(enrollments.count) unique enrollments from database")
            
        } catch {
            print("⚠️ MyCoursesVM: Failed to fetch enrollments")
            dump(error)
            self.enrollments = []
        }
    }
    
    // Helper to calculate remaining time
    private func calculateRemainingTime(duration: String, progress: Double) -> String {
        // Parse duration like "8h 30m" or "12h 0m"
        let components = duration.components(separatedBy: CharacterSet.decimalDigits.inverted)
        let numbers = components.compactMap { Int($0) }
        
        guard numbers.count >= 2 else { return "Time remaining" }
        
        let totalMinutes = numbers[0] * 60 + numbers[1]
        let remainingMinutes = Int(Double(totalMinutes) * (1 - progress / 100))
        
        let hours = remainingMinutes / 60
        let minutes = remainingMinutes % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m left"
        } else {
            return "\(minutes)m left"
        }
    }
    
    // MARK: - Submit Review
    func submitReview(courseId: UUID, rating: Int, reviewText: String) async throws {
        print("📝 MyCoursesVM: Attempting to submit review for course: \(courseId)")
        let session = try await client.auth.session
        let userID = session.user.id
        
        struct CourseReview: Encodable {
            let user_id: UUID
            let course_id: UUID
            let rating: Int
            let review_text: String?
        }
        
        let review = CourseReview(
            user_id: userID,
            course_id: courseId,
            rating: rating,
            review_text: reviewText.isEmpty ? nil : reviewText
        )
        
        do {
            try await client
                .from("course_reviews")
                .upsert(review, onConflict: "user_id,course_id")
                .execute()
            
            print("✅ MyCoursesVM: Review upserted successfully for course \(courseId)")
            
            // Notify other views to refresh their review stats
            NotificationCenter.default.post(name: .ReviewSubmitted, object: nil)
        } catch {
            print("❌ MyCoursesVM: Review submission failed for course \(courseId). Error: \(error.localizedDescription)")
            print("Full error details: \(error)")
            throw error
        }
    }
}

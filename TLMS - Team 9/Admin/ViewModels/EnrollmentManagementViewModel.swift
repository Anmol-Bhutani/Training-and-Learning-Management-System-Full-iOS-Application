import Foundation
import Combine
import SwiftUI
import Supabase

@MainActor
class EnrollmentManagementViewModel: ObservableObject {
    private let client = SupabaseService.shared.client
    
    // Enrollment data
    @Published private(set) var enrollments: [Enrollment] = []
    
    // Institute enrollment requests
    @Published private(set) var instituteRequests: [InstituteEnrollmentRequest] = []
    
    // Search and filter properties
    @Published var searchText: String = ""
    @Published var selectedCourse: String = "All"
    @Published var selectedStatus: EnrollmentStatus? = nil
    
    // Loading State
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    init() {
        Task {
            await fetchEnrollments()
            await fetchInstituteRequests()
        }
    }
    
    // Refresh all data (for pull-to-refresh)
    func refreshAll() async {
        print("🔄 EnrollmentVM: Refreshing all data...")
        await fetchEnrollments()
        await fetchInstituteRequests()
        print("✅ EnrollmentVM: Refresh complete")
    }
    
    // Fix approved requests that don't have enrollments
    func fixApprovedRequests() async {
        print("🔧 EnrollmentVM: Checking for approved requests without enrollments...")
        
        let approvedRequests = instituteRequests.filter { $0.status.lowercased() == "approved" }
        print("🔧 EnrollmentVM: Found \(approvedRequests.count) approved requests")
        
        for request in approvedRequests {
            do {
                // Check if enrollment already exists
                struct ExistingEnrollment: Decodable {
                    let id: UUID
                }
                
                let existing: [ExistingEnrollment] = try await client
                    .from("course_enrollments")
                    .select("id")
                    .eq("user_id", value: request.user_id)
                    .eq("course_id", value: request.course_id)
                    .execute()
                    .value
                
                if existing.isEmpty {
                    // Create the missing enrollment
                    struct EnrollmentInsert: Encodable {
                        let user_id: UUID
                        let course_id: UUID
                        let progress: Double
                    }
                    
                    let newEnrollment = EnrollmentInsert(
                        user_id: request.user_id,
                        course_id: request.course_id,
                        progress: 0.0
                    )
                    
                    try await client
                        .from("course_enrollments")
                        .insert(newEnrollment)
                        .execute()
                    
                    print("✅ EnrollmentVM: Created missing enrollment for \(request.learner_name ?? "unknown") in \(request.course_title ?? "unknown")")
                } else {
                    print("ℹ️ EnrollmentVM: Enrollment already exists for \(request.learner_name ?? "unknown")")
                }
            } catch {
                print("❌ EnrollmentVM: Failed to fix enrollment for \(request.learner_name ?? "unknown")")
                dump(error)
            }
        }
        
        // Refresh to show updated enrollments
        await fetchEnrollments()
        print("✅ EnrollmentVM: Fix complete")
    }
    
    // Computed property for filtered institute requests
    var filteredInstituteRequests: [InstituteEnrollmentRequest] {
        instituteRequests.filter { request in
            // Filter by search text
            let searchMatch = searchText.isEmpty ||
                (request.learner_name?.lowercased().contains(searchText.lowercased()) ?? false) ||
                (request.course_title?.lowercased().contains(searchText.lowercased()) ?? false)
            
            // Filter by selected status (Segmented control)
            let statusMatch: Bool
            if let selected = selectedStatus {
                switch selected {
                case .pending:
                    statusMatch = request.status.lowercased() == "pending"
                case .active, .approved:
                    statusMatch = request.status.lowercased() == "approved"
                case .rejected:
                    statusMatch = request.status.lowercased() == "rejected"
                default:
                    statusMatch = true
                }
            } else {
                statusMatch = true // "All"
            }
            
            return searchMatch && statusMatch
        }
    }
    
    // Legacy filtered enrollments (Optional: keep or remove depending on if regular enrollments are still needed elsewhere)
    var filteredEnrollments: [Enrollment] {
        enrollments.filter { enrollment in
            guard enrollment.status != .removed else { return false }
            let courseMatch = (selectedCourse == "All" || enrollment.courseName == selectedCourse)
            let statusMatch = (selectedStatus == nil || enrollment.status == selectedStatus)
            let searchMatch = searchText.isEmpty ||
                enrollment.learnerName.lowercased().contains(searchText.lowercased()) ||
                enrollment.courseName.lowercased().contains(searchText.lowercased())
            return courseMatch && statusMatch && searchMatch
        }
    }
    
    // All unique courses for filter
    var allCourses: [String] {
        let courses = Set(enrollments.map { $0.courseName })
        return ["All"] + courses.sorted()
    }
    
    // MARK: - API Calls
    
    func fetchEnrollments() async {
        isLoading = true
        errorMessage = nil
        
        do {
            struct JoinedData: Decodable {
                let id: UUID
                let user_id: UUID
                let course_id: UUID
                let learnerprofiles: ProfileInfo?
                let new_courses: CourseInfo?
                
                struct ProfileInfo: Decodable {
                    let full_name: String
                }
                
                struct CourseInfo: Decodable {
                    let title: String
                }
            }
            
            // Fetch enrollments with joined learner and course data (no status column)
            let data: [JoinedData] = try await client
                .from("course_enrollments")
                .select("id, user_id, course_id, learnerprofiles(full_name), new_courses(title)")
                .execute()
                .value
            
            self.enrollments = data.compactMap { item in
                guard let learnerName = item.learnerprofiles?.full_name,
                      let courseName = item.new_courses?.title else {
                    print("⚠️ EnrollmentVM: Skipping enrollment with missing data")
                    return nil
                }
                
                // All enrollments are considered active (no status column in DB)
                return Enrollment(
                    id: item.id,
                    learnerId: item.user_id,
                    courseId: item.course_id,
                    learnerName: learnerName,
                    courseName: courseName,
                    status: .active
                )
            }
            print("✅ EnrollmentVM: Fetched \(self.enrollments.count) enrollments")
            
        } catch {
            print("❌ EnrollmentVM: Failed to fetch enrollments")
            dump(error)
            errorMessage = "Failed to load enrollments"
        }
        
        isLoading = false
    }
    
    // MARK: - Actions
    
    // Update status generic helper
    private func updateStatus(id: UUID, newStatus: EnrollmentStatus) async {
        do {
            try await client
                .from("course_enrollments")
                .update(["status": newStatus.rawValue.lowercased()]) // Assuming DB stores lowercase
                .eq("id", value: id)
                .execute()
            
            // Optimistic update
            if let idx = enrollments.firstIndex(where: { $0.id == id }) {
                enrollments[idx].status = newStatus
            }
            print("✅ EnrollmentVM: Updated status to \(newStatus.rawValue)")
        } catch {
            print("❌ EnrollmentVM: Failed to update status")
            dump(error)
            errorMessage = "Failed to update enrollment status"
        }
    }
    
    // Approve a pending enrollment
    func approveEnrollment(_ enrollment: Enrollment) {
        Task {
            await updateStatus(id: enrollment.id, newStatus: .active)
        }
    }

    // Reject a pending enrollment
    func rejectEnrollment(_ enrollment: Enrollment) {
        Task {
             await updateStatus(id: enrollment.id, newStatus: .rejected)
        }
    }

    // Suspend an enrollment
    func suspendEnrollment(_ enrollment: Enrollment) {
        Task {
             await updateStatus(id: enrollment.id, newStatus: .suspended)
        }
    }

    // Activate an enrollment (from suspended)
    func activateEnrollment(_ enrollment: Enrollment) {
        Task {
             await updateStatus(id: enrollment.id, newStatus: .active)
        }
    }
    
    // Remove learner from course
    func removeEnrollment(_ enrollment: Enrollment) {
        Task {
            do {
                try await client
                    .from("course_enrollments")
                    .delete()
                    .eq("id", value: enrollment.id)
                    .execute()
                
                // Optimistic remove
                if let idx = enrollments.firstIndex(where: { $0.id == enrollment.id }) {
                    enrollments.remove(at: idx) // Or mark as removed if we want to keep in memory temporarily?
                    // User prompt implies "remove", so removing from list is correct.
                }
                print("✅ EnrollmentVM: Deleted enrollment \(enrollment.id)")
            } catch {
                print("❌ EnrollmentVM: Failed to delete enrollment")
                dump(error)
                errorMessage = "Failed to delete enrollment"
            }
        }
    }
    
    // MARK: - Institute Enrollment Requests
    
    func fetchInstituteRequests() async {
        isLoading = true
        defer { isLoading = false }
        do {
            // Simple struct for basic data (no joins needed)
            struct SimpleInstituteRequest: Decodable {
                let id: UUID
                let user_id: UUID
                let course_id: UUID
                let institute_code: String?
                let status: String
                let requested_at: Date?
                let reviewed_at: Date?
                let reviewed_by: UUID?
                let notes: String?
            }
            
            // Fetch institute requests without joins
            let data: [SimpleInstituteRequest] = try await client
                .from("institute_enrollment_requests")
                .select("*")
                .order("requested_at", ascending: false)
                .execute()
                .value
            
            print("📦 EnrollmentVM: Raw institute requests fetched: \(data.count)")
            
            // Helper structs for fetching names
            struct ProfileName: Decodable {
                let full_name: String?
            }
            struct CourseTitle: Decodable {
                let title: String
            }
            
            // Convert to model and fetch names separately
            var requests: [InstituteEnrollmentRequest] = []
            
            for item in data {
                var request = InstituteEnrollmentRequest(
                    id: item.id,
                    user_id: item.user_id,
                    course_id: item.course_id,
                    institute_code: item.institute_code,
                    status: item.status,
                    requested_at: item.requested_at,
                    reviewed_at: item.reviewed_at,
                    reviewed_by: item.reviewed_by,
                    notes: item.notes
                )
                
                // Fetch learner name
                do {
                    let profile: ProfileName = try await client
                        .from("learnerprofiles")
                        .select("full_name")
                        .eq("id", value: item.user_id)
                        .single()
                        .execute()
                        .value
                    request.learner_name = profile.full_name ?? "Unknown Learner"
                } catch {
                    print("⚠️ Could not fetch learner name for \(item.user_id)")
                    request.learner_name = "Unknown Learner"
                }
                
                // Fetch course title
                do {
                    let course: CourseTitle = try await client
                        .from("new_courses")
                        .select("title")
                        .eq("id", value: item.course_id)
                        .single()
                        .execute()
                        .value
                    request.course_title = course.title
                } catch {
                    print("⚠️ Could not fetch course title for \(item.course_id)")
                    request.course_title = "Unknown Course"
                }
                
                requests.append(request)
            }
            
            self.instituteRequests = requests
            print("✅ EnrollmentVM: Fetched \(self.instituteRequests.count) institute requests")
            
        } catch {
            print("❌ EnrollmentVM: Failed to fetch institute requests")
            dump(error)
        }
    }
    
    // Computed property for pending institute requests
    var pendingInstituteRequests: [InstituteEnrollmentRequest] {
        let pending = instituteRequests.filter { 
            let status = $0.status.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            return status == "pending"
        }
        print("📊 EnrollmentVM: Total requests: \(instituteRequests.count), Pending: \(pending.count)")
        print("📊 EnrollmentVM: All statuses: \(instituteRequests.map { $0.status })")
        return pending
    }
    
    // Approve an institute enrollment request
    func approveInstituteRequest(_ request: InstituteEnrollmentRequest) {
        Task { @MainActor in
            do {
                print("🔄 EnrollmentVM: Approving institute request for \(request.learner_name ?? "unknown")...")
                
                // 1. Update request status to approved
                try await client
                    .from("institute_enrollment_requests")
                    .update(["status": "approved", "reviewed_at": ISO8601DateFormatter().string(from: Date())])
                    .eq("id", value: request.id)
                    .execute()
                
                print("✅ EnrollmentVM: Updated request status to approved")
                
                // 2. Create actual enrollment in course_enrollments
                struct EnrollmentInsert: Encodable {
                    let user_id: UUID
                    let course_id: UUID
                    let progress: Double
                }
                
                let newEnrollment = EnrollmentInsert(
                    user_id: request.user_id,
                    course_id: request.course_id,
                    progress: 0.0
                )
                
                try await client
                    .from("course_enrollments")
                    .insert(newEnrollment)
                    .execute()
                
                print("✅ EnrollmentVM: Created new enrollment in course_enrollments")
                
                // Update locally
                if let idx = self.instituteRequests.firstIndex(where: { $0.id == request.id }) {
                    self.instituteRequests[idx].status = "approved"
                }
                
                // Refresh enrollments to show in active list if needed elsewhere
                await fetchEnrollments()
                
                print("✅ EnrollmentVM: Approved institute request and created enrollment successfully")
            } catch {
                print("❌ EnrollmentVM: Failed to approve institute request")
                dump(error)
                self.errorMessage = "Failed to approve request: \(error.localizedDescription)"
            }
        }
    }
    
    // Reject an institute enrollment request
    func rejectInstituteRequest(_ request: InstituteEnrollmentRequest) {
        Task { @MainActor in
            do {
                print("🔄 EnrollmentVM: Rejecting institute request for \(request.learner_name ?? "unknown")...")
                
                try await client
                    .from("institute_enrollment_requests")
                    .update(["status": "rejected", "reviewed_at": ISO8601DateFormatter().string(from: Date())])
                    .eq("id", value: request.id)
                    .execute()
                
                // Update locally
                if let idx = self.instituteRequests.firstIndex(where: { $0.id == request.id }) {
                    self.instituteRequests[idx].status = "rejected"
                }
                
                print("✅ EnrollmentVM: Rejected institute request")
            } catch {
                print("❌ EnrollmentVM: Failed to reject institute request")
                dump(error)
                self.errorMessage = "Failed to reject request: \(error.localizedDescription)"
            }
        }
    }
}

import SwiftUI
import Combine
import Supabase

@MainActor
class AssistantOverlayViewModel: ObservableObject {
    @Published var lastResponse: String = "Hi! I'm your assistant. How can I help you today?"
    @Published var isListening: Bool = false
    @Published var isProcessing: Bool = false
    @Published var shouldDismiss: Bool = false
    
    // Services
    @Published var speechManager = SpeechManager()
    @Published var voiceManager = VoiceOutputManager()
    private let navManager = AssistantNavigationManager.shared
    private let router = RoleRouter.shared
    
    private var cancellables = Set<AnyCancellable>()
    private var currentTask: Task<Void, Never>?
    
    init() {}
    
    func processQuery(_ query: String) {
        let lowerQuery = query.lowercased()
        isProcessing = true
        
        // Hardcoded quick handling for common navigation queries for better UX
        if let role = router.role {
            if lowerQuery.contains("dashboard") {
                performNavigation(role == .learner ? .learnerDashboard : (role == .educator ? .educatorDashboard : .adminDashboard), role: role)
                finalizeNavigationResponse("Dashboard")
                return
            } else if lowerQuery.contains("new courses") || lowerQuery.contains("search") {
                performNavigation(.learnerNewCourses, role: role)
                finalizeNavigationResponse("New Courses")
                return
            } else if lowerQuery.contains("courses") {
                performNavigation(role == .learner ? .learnerMyCourses : .educatorCourses, role: role)
                finalizeNavigationResponse(role == .learner ? "My Courses" : "Courses")
                return
            } else if lowerQuery.contains("profile") {
                performNavigation(role == .learner ? .learnerProfile : (role == .educator ? .educatorProfile : .adminProfile), role: role)
                finalizeNavigationResponse("Profile")
                return
            } else if lowerQuery.contains("community") {
                performNavigation(.educatorCommunity, role: role)
                finalizeNavigationResponse("Community")
                return
            } else if lowerQuery.contains("user") && role == .admin {
                performNavigation(.adminUsers, role: role)
                finalizeNavigationResponse("Users")
                return
            } else if lowerQuery.contains("top") || lowerQuery.contains("best") || lowerQuery.contains("recommend") || lowerQuery.contains("latest") {
                currentTask?.cancel()
                currentTask = Task {
                    let response = await self.fetchAndDescribeCourses()
                    self.lastResponse = response
                    self.voiceManager.speak(response)
                    self.isProcessing = false
                }
                return
            }
        }
        
        currentTask?.cancel()
        currentTask = Task {
            guard let currentRole = self.router.role else {
                self.lastResponse = "Please log in to use the assistant features."
                self.isProcessing = false
                return
            }
            
            do {
                let aiService = AIServiceFactory.shared.getService()
                let intent = try await aiService.interpretIntent(query: lowerQuery, role: currentRole)
                
                if Task.isCancelled { return }
                
                switch intent {
                case .navigate(let destination):
                    self.performNavigation(destination, role: currentRole)
                    self.lastResponse = "Navigating to \(destination.rawValue.replacingOccurrences(of: "learner", with: "").replacingOccurrences(of: "educator", with: "").replacingOccurrences(of: "admin", with: ""))..."
                    self.voiceManager.speak(self.lastResponse)
                    
                    // Dismiss after a short delay so user can hear the response
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        self.shouldDismiss = true
                    }
                    
                case .describeCourse(let title):
                    if let title = title {
                        if let course = await self.searchCourseByName(in: title) {
                            self.navManager.learnerTab = 1
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                self.navManager.selectedCourse = course
                            }
                            let response = "Here is the description for \(course.title). \(course.description ?? "No description available.")"
                            self.lastResponse = response
                            self.voiceManager.speak(response)
                        } else {
                            let response = "I couldn't find a course named \(title). Let me show you our top rated courses instead."
                            self.lastResponse = response
                            self.voiceManager.speak(response)
                            let topCoursesResponse = await self.fetchAndDescribeCourses()
                            self.lastResponse = topCoursesResponse
                            self.voiceManager.speak(topCoursesResponse)
                        }
                    } else {
                        let response = await self.fetchAndDescribeCourses()
                        self.lastResponse = response
                        self.voiceManager.speak(response)
                    }
                    
                case .readContent:
                    let content = AssistantContentManager.shared.currentContent
                    let pageTitle = AssistantContentManager.shared.currentPageTitle
                    if content.isEmpty {
                        self.lastResponse = "I don't see any readable content on this page."
                    } else {
                        self.lastResponse = "Reading from \(pageTitle): \(content)"
                        self.voiceManager.speak(content)
                    }
                    
                case .general(let response):
                    self.lastResponse = response
                    self.voiceManager.speak(response)
                    
                case .unknown:
                    self.lastResponse = "I'm not exactly sure how to help with that. Try asking me to open a tab, describe a course, or read this page."
                    self.voiceManager.speak(self.lastResponse)
                }
            } catch {
                print("Assist Error: \(error)")
                self.lastResponse = "I'm having trouble processing that right now. \(error.localizedDescription)"
            }
            
            self.isProcessing = false
        }
    }
    
    private func fetchAndDescribeCourses() async -> String {
        do {
            struct ReviewStat: Decodable {
                let course_id: UUID
                let rating: Int
            }
            
            // 1. Fetch all reviews to calculate actual ratings
            let allReviews: [ReviewStat] = try await SupabaseService.shared.client
                .from("course_reviews")
                .select("course_id, rating")
                .execute()
                .value
            
            // 2. Group by course_id and calculate average
            var stats: [UUID: (sum: Int, count: Int)] = [:]
            for r in allReviews {
                let current = stats[r.course_id] ?? (sum: 0, count: 0)
                stats[r.course_id] = (sum: current.sum + r.rating, count: current.count + 1)
            }
            
            // 3. Sort IDs by average rating (only those with reviews)
            let topRatedIDs = stats.map { (key: $0.key, avg: Double($0.value.sum) / Double($0.value.count), count: $0.value.count) }
                .sorted { 
                    if $0.avg != $1.avg { return $0.avg > $1.avg }
                    return $0.count > $1.count
                }
                .prefix(3)
                .map { $0.key }
            
            if topRatedIDs.isEmpty {
                // FALLBACK: If no reviews, fetch latest 3 courses
                let latestCourses: [CourseModel] = try await SupabaseService.shared.client
                    .from("new_courses")
                    .select()
                    .order("created_at", ascending: false)
                    .limit(3)
                    .execute()
                    .value
                
                if latestCourses.isEmpty {
                    return "I couldn't find any courses to recommend at the moment."
                }
                
                var description = "We don't have enough reviews for top ratings yet, but here are our latest courses: "
                for course in latestCourses {
                    description += "\(course.title). "
                }
                return description
            }
            
            // 4. Fetch the actual course models for these IDs
            var courses: [CourseModel] = []
            for id in topRatedIDs {
                if let course: CourseModel = try? await SupabaseService.shared.client
                    .from("new_courses")
                    .select()
                    .eq("id", value: id)
                    .single()
                    .execute()
                    .value {
                    
                    var mutableCourse = course
                    let courseStats = stats[id]!
                    mutableCourse.rating = Double(courseStats.sum) / Double(courseStats.count)
                    mutableCourse.review_count = courseStats.count
                    courses.append(mutableCourse)
                }
            }
            
            if courses.isEmpty {
                return "I couldn't find any courses with reviews to describe at the moment."
            }
            
            var description = "Based on user reviews, our top courses are: "
            for course in courses {
                let ratingStr = String(format: "%.1f", course.rating)
                let reviewsStr = course.review_count == 1 ? "1 review" : "\(course.review_count ?? 0) reviews"
                description += "\(course.title), which has a \(ratingStr) star rating from \(reviewsStr). "
            }
            
            return description
        } catch {
            print("Assistant Error Fetching Courses: \(error)")
            return "Sorry, I couldn't retrieve the top course recommendations right now. Let me know if I can help with anything else!"
        }
    }
    
    private func performNavigation(_ destination: AssistantNavigationManager.Destination, role: UserRole?) {
        var finalDest = destination
        
        if destination == .learnerProfile {
            switch role {
            case .admin: finalDest = .adminProfile
            case .educator: finalDest = .educatorProfile
            case .learner: finalDest = .learnerProfile
            default: break
            }
        }
        
        navManager.navigate(to: finalDest)
    }

    private func searchCourseByName(in transcript: String) async -> CourseModel? {
        do {
            let courses: [CourseModel] = try await SupabaseService.shared.client
                .from("new_courses")
                .select()
                .execute()
                .value
            
            let lowerTranscript = transcript.lowercased()
            return courses.first { course in
                lowerTranscript.contains(course.title.lowercased())
            }
        } catch {
            return nil
        }
    }
    
    func startVoiceSession() {
        currentTask?.cancel()
        voiceManager.stop()
        speechManager.transcript = ""
        speechManager.startRecording()
        isListening = true
    }
    
    func stopVoiceSession() {
        speechManager.stopRecording()
        isListening = false
        
        let transcript = speechManager.transcript
        if !transcript.isEmpty {
            processQuery(transcript)
        }
    }
    
    private func finalizeNavigationResponse(_ destinationName: String) {
        self.lastResponse = "Navigating to \(destinationName)..."
        self.voiceManager.speak(self.lastResponse)
        self.isProcessing = false
        
        // Dismiss after a short delay so user can hear the response
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.shouldDismiss = true
        }
    }
}

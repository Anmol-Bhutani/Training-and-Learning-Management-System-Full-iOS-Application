
import Foundation
import Supabase
import Combine
import CoreML

@MainActor
final class RecommendationViewModel: ObservableObject {
    
    @Published var recommendedCourses: [RecommendedCourse] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let client = SupabaseService.shared.client
    private var mlModel: CourseRecommender?
    
    init() {
        // Load the ML model
        do {
            let config = MLModelConfiguration()
            mlModel = try CourseRecommender(configuration: config)
            print("✅ CourseRecommender ML model loaded successfully")
        } catch {
            print("❌ Failed to load CourseRecommender ML model: \(error)")
            mlModel = nil
        }
    }
    
    struct RecommendedCourse: Identifiable {
        let id: UUID
        let title: String
        let category: String
        let author: String
        let match: Int
        let thumbnail_url: String?
    }
    
    // MARK: - Fetch ML-Powered Recommendations
    func fetchRecommendations() {
        Task {
            isLoading = true
            errorMessage = nil
            
            do {
                // 1. Fetch from database
                var userProfile = try await fetchUserProfile()
                var enrolledCourses = try await fetchEnrolledCourses()
                var availableCourses = try await fetchAvailableCourses()
                
                // 2. Generate recommendations using ML model
                if availableCourses.isEmpty {
                    print("⚠️ RecommendationVM: No available courses found to recommend.")
                    self.recommendedCourses = []
                } else {
                    let recommendations = await generateMLRecommendations(
                        userProfile: userProfile,
                        enrolledCourses: enrolledCourses,
                        availableCourses: availableCourses
                    )
                    self.recommendedCourses = recommendations
                }
                print("✅ RecommendationVM: DB path successful (Using \(availableCourses.count) courses)")
                
            } catch {
                print("❌ RecommendationVM: DB fetch failed with error: \(error)")
                errorMessage = "Failed to load recommendations."
                self.recommendedCourses = []
            }
            
            isLoading = false
        }
    }
    
    // MARK: - User Profile
    private func fetchUserProfile() async throws -> UserProfileData {
        let session = try await client.auth.session
        let userID = session.user.id
        
        struct Profile: Decodable {
            let first_name: String
            let department: String?
            let role: String
        }
        
        let profile: Profile = try await client
            .from("learnerprofiles")
            .select("first_name, department, role")
            .eq("id", value: userID)
            .single()
            .execute()
            .value
        
        // Fetch user's learning stats
        struct Stats: Decodable {
            let courses_enrolled: Int?
            let hours_spent: Int?
            let certifications_achieved: Int?
        }
        
        let stats: Stats? = try? await client
            .from("learner_stats")
            .select("courses_enrolled, hours_spent, certifications_achieved")
            .eq("user_id", value: userID)
            .single()
            .execute()
            .value
        
        let defaultStats = Stats(courses_enrolled: 0, hours_spent: 0, certifications_achieved: 0)
        
        return UserProfileData(
            department: profile.department ?? "General",
            coursesEnrolled: stats?.courses_enrolled ?? defaultStats.courses_enrolled ?? 0,
            hoursSpent: stats?.hours_spent ?? defaultStats.hours_spent ?? 0,
            certificationsAchieved: stats?.certifications_achieved ?? defaultStats.certifications_achieved ?? 0
        )
    }
    
    // MARK: - Enrolled Courses (Resume Learning)
    private func fetchEnrolledCourses() async throws -> [EnrolledCourseInfo] {
        let session = try await client.auth.session
        let userID = session.user.id
        
        struct Enrollment: Decodable {
            let id: UUID
            let course_id: UUID
            let progress: Double
            let new_courses: CourseInfo?
            
            struct CourseInfo: Decodable {
                let title: String
                let category: String
                let level: String
                let instructor_name_manual: String?
            }
        }
        
        // Fetch user's enrollments with joined course data
        let enrollments: [Enrollment] = try await client
            .from("course_enrollments")
            .select("id, course_id, progress, new_courses(title, category, level, instructor_name_manual)")
            .eq("user_id", value: userID)
            .order("last_accessed", ascending: false)
            .limit(10)
            .execute()
            .value
        
        // Map to our internal model
        return enrollments.compactMap { enrollment in
            guard let course = enrollment.new_courses else { return nil }
            return EnrolledCourseInfo(
                id: enrollment.id,
                courseId: enrollment.course_id,
                title: course.title,
                category: course.category,
                level: course.level,
                progress: enrollment.progress
            )
        }
    }
    
    // MARK: - Available Courses
    private func fetchAvailableCourses() async throws -> [CourseData] {
        struct Course: Decodable {
            let id: UUID
            let title: String
            let category: String
            let instructor_name_manual: String?
            let level: String
            let duration: String?
            let thumbnail_url: String?
        }
        
        let courses: [Course] = try await client
            .from("new_courses")
            .select("id, title, category, instructor_name_manual, level, duration, thumbnail_url")
            .eq("status", value: "active")
            .limit(50)
            .execute()
            .value
        
        return courses.map { course in
            CourseData(
                id: course.id,
                title: course.title,
                category: course.category,
                author: course.instructor_name_manual ?? "Unknown Instructor",
                level: course.level,
                duration: course.duration ?? "N/A",
                thumbnail_url: course.thumbnail_url
            )
        }
    }
    
    // MARK: - ML Prediction
    private func generateMLRecommendations(
        userProfile: UserProfileData,
        enrolledCourses: [EnrolledCourseInfo],
        availableCourses: [CourseData]
    ) async -> [RecommendedCourse] {
        
        guard let model = mlModel else {
            print("⚠️ ML model not available, using empty recommendations")
            return []
        }
        
        var categoryProbabilities: [String: Double] = [:]
        
        // 1. Identify "Starting Interests" from Resume Learning
        // If no enrollments, use user's department as the initial seed for discovery
        let seedInterests = enrolledCourses.isEmpty ? [userProfile.department] : enrolledCourses.map { $0.category }
        
        // 2. Ask the ML Model to "Fill the Gaps"
        print("🧠 ML Seeding with interests: \(seedInterests)")
        
        for interest in Set(seedInterests) {
            do {
                // 🎯 MAP to the specific strings the ML model expects (lowercase)
                let modelCategory = mapToModelCategory(interest)
                let modelLevel = mapToModelLevel("Intermediate") // Standardizing for discovery
                
                // 🎯 Baseline: Current interests should always have a high match probability
                categoryProbabilities[modelCategory] = 0.8
                
                print("   🔍 Predicting for mapped interest: '\(modelCategory)' (from '\(interest)')")
                
                let input = CourseRecommenderInput(
                    user_id: Int64(userProfile.coursesEnrolled),
                    interest: modelCategory,
                    level: modelLevel,
                    completed: Int64(userProfile.certificationsAchieved)
                )
                
                let prediction = try await model.prediction(input: input)
                
                // 🎯 DYNAMIC FEATURE INSPECTION
                // Some models use 'classProbability', others use 'targetProbability' or 'probabilities'
                var foundProbabilities = false
                
                // Try to find any dictionary feature in the output
                for featureName in prediction.featureNames {
                    if let probabilities = prediction.featureValue(for: featureName)?.dictionaryValue {
                        print("   ✅ Found ML probabilities in feature: '\(featureName)'")
                        foundProbabilities = true
                        for (categoryObj, probObj) in probabilities {
                            if let cat = categoryObj as? String, let prob = probObj as? Double {
                                categoryProbabilities[cat] = max(categoryProbabilities[cat] ?? 0.0, prob)
                            }
                        }
                    }
                }
                
                if !foundProbabilities {
                    print("   ⚠️ No probability dictionary found in output features: \(prediction.featureNames)")
                    // Fallback: If no dict, at least use the 'target' class as a 100% match
                    if let targetClass = prediction.featureValue(for: "target")?.stringValue {
                        print("   💡 Using predicted target class: '\(targetClass)' as 100% match")
                        categoryProbabilities[targetClass] = 1.0
                    }
                }
            } catch {
                print("⚠️ ML Inference failed for seed interest '\(interest)': \(error)")
            }
        }
        
        // 3. Match and Score Available Courses
        var recommendations: [RecommendedCourse] = []
        print("🔎 Scoring \(availableCourses.count) available courses...")
        
        for course in availableCourses {
            // Skip courses the user is already taking
            if enrolledCourses.contains(where: { $0.title == course.title }) {
                continue
            }
            
            // Get the match score directly from the ML model's predicted probability
            // for this specific course category.
            // 🎯 MAP the course category to the model's expected string for lookup
            let modelCategory = mapToModelCategory(course.category)
            let mlMatchProbability = categoryProbabilities[modelCategory] ?? 0.0
            
            // Convert to 0-100 percentage for display
            let matchScore = Int(mlMatchProbability * 100)
            
            print("   - Course: '\(course.title)' | Category: '\(course.category)' | Mapped: '\(modelCategory)' | Probability: \(mlMatchProbability) | Score: \(matchScore)%")
            
            // Inclusion criteria (threshold)
            if matchScore >= 0 {
                recommendations.append(RecommendedCourse(
                    id: course.id,
                    title: course.title,
                    category: course.category,
                    author: course.author,
                    match: matchScore,
                    thumbnail_url: course.thumbnail_url
                ))
            }
        }
        
        // 4. Sort by the ML match score and return top results
        let topResults = recommendations
            .sorted { $0.match > $1.match }
            .prefix(5)
            .map { $0 }
            
        print("🎯 ML autonomously picked \(topResults.count) courses (Total pool: \(recommendations.count))")
        return topResults
    }
    
    // MARK: - Category Mapping (Fix for ML Error)
    /// Translates UI-friendly categories to the specific strings expected by the Core ML model
    private func mapToModelCategory(_ appCategory: String) -> String {
        let category = appCategory.lowercased()
        
        if category.contains("security") || category.contains("cyber") {
            return "cybersecurity"
        } else if category.contains("mobile") || category.contains("software") || category.contains("backend") || category.contains("web") || category.contains("programming") {
            return "software_dev"
        } else if category.contains("design") || category.contains("ux") || category.contains("ui") || category.contains("user experience") {
            return "ui_ux"
        } else if category.contains("data") || category.contains("analytics") {
            return "data_science"
        } else if category.contains("cloud") {
            return "cloud"
        } else if category.contains("ai") || category.contains("machine learning") {
            return "ai_ml"
        } else if category.contains("iot") {
            return "iot"
        } else if category.contains("blockchain") {
            return "blockchain"
        } else if category.contains("marketing") {
            return "digital_marketing"
        } else if category.contains("commerce") {
            return "commerce"
        }
        
        return "software_dev" // Default fallback for unknown strings
    }
    
    // MARK: - Level Mapping
    /// Translates UI-friendly levels to the specific lowercase strings expected by the Core ML model
    private func mapToModelLevel(_ appLevel: String) -> String {
        let level = appLevel.lowercased()
        
        // Match specific classes expected by model: advanced, beginner, expert, intermediate, master
        if level.contains("begin") {
            return "beginner"
        } else if level.contains("inter") {
            return "intermediate"
        } else if level.contains("adv") {
            return "advanced"
        } else if level.contains("exp") {
            return "expert"
        } else if level.contains("mast") {
            return "master"
        }
        
        return "intermediate" // Default
    }
    
    // MARK: - Calculate Match Score
    private func calculateMatchFromPrediction(
        _ prediction: CourseRecommenderOutput,
        userProfile: UserProfileData,
        course: CourseData
    ) -> Int {
        // The ML model outputs a predicted class/score
        // Rely purely on the model's prediction for similarity and gap filling
        
        if let targetValue = prediction.featureValue(for: "target")?.int64Value {
            // Model outputs 0-100 match directly
            return Int(targetValue)
        } else if let probabilities = prediction.featureValue(for: "classProbability")?.dictionaryValue {
            // Model outputs class probabilities, take the max confidence
            let maxProb = probabilities.values.compactMap { $0.doubleValue }.max() ?? 0.0
            return Int(maxProb * 100)
        }
        
        return 50 // Neural default if prediction structure is unknown
    }
    
    // MARK: - Helper Models
    
    private struct EnrolledCourseInfo {
        let id: UUID
        let courseId: UUID
        let title: String
        let category: String
        let level: String
        let progress: Double
    }
    
    private struct UserProfileData {
        let department: String
        let coursesEnrolled: Int
        let hoursSpent: Int
        let certificationsAchieved: Int
    }
    
    private struct CourseData {
        let id: UUID
        let title: String
        let category: String
        let author: String
        let level: String
        let duration: String
        let thumbnail_url: String?
    }
}

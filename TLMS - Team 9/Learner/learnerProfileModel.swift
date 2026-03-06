
import Foundation

struct LearnerProfileData {
    let user: LearnerUser
    let progress: LearnerProgress
    let stats: LearnerProfileStats
    let recentQuizzes: [LearnerQuizResult]
    let recentCourses: [LearnerCourseProgress]
    let preferences: LearnerPreferences
    let appInfo: LearnerAppInfo
}

struct LearnerUser {
    let id: UUID
    let name: String
    let email: String
    let department: String?
    let avatarUrl: String
}

struct LearnerProfileStats {
    let coursesEnrolled: Int
    let hoursSpent: Int
    let certificationsAchieved: Int
}

struct LearnerProgress {
    let overallCompletion: Int
    let aheadCourses: Int
    let averageQuizScore: Int
}

// MARK: - Course Progress Model

struct LearnerCourseProgress: Identifiable {
    let id: UUID
    let courseId: UUID
    let title: String
    let progress: Double
    let thumbnailUrl: String?
    let isCompleted: Bool
    let lastAccessed: Date?
    
    var progressPercentage: Int {
        Int(progress)
    }
}

// MARK: - Quiz Result Model

struct LearnerQuizResult: Identifiable {
    let id: UUID
    let quizId: UUID
    let title: String
    let date: String
    let score: Int
    let correct: Int
    let incorrect: Int
    let totalQuestions: Int
}

struct LearnerPreferences {
    var notificationsEnabled: Bool = true
}

struct LearnerAppInfo {
    let version: String
    let build: String
}


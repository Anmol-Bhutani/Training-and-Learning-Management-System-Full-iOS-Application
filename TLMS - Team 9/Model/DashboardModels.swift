

import Foundation

// MARK: - Calendar
struct CalendarEvent: Identifiable, Codable {
    let id: UUID
    let user_id: UUID?
    let course_id: UUID?
    let title: String
    let event_type: String // 'assignment', 'test', 'class'
    let event_date: Date
    let time_label: String?
    
    enum EventType: String {
        case assignment, test, classType = "class"
        
        var colorName: String {
            switch self {
            case .assignment: return "red"
            case .test: return "blue"
            case .classType: return "green"
            }
        }
    }
    
    var type: EventType {
        EventType(rawValue: event_type) ?? .assignment
    }
}

// MARK: - Enrollments
struct CourseEnrollment: Identifiable, Codable {
    let id: UUID
    let user_id: UUID
    let course_id: UUID
    let progress: Double
    let last_accessed: Date
    let current_module: String?
    let remaining_time_label: String?
    
    // Joined data from new_courses
    var course_title: String? = nil
    var course_thumbnail_url: String? = nil
    var instructor_name: String? = nil
}

// MARK: - Stats
struct LearnerDashboardStats: Codable {
    let courses_enrolled: Int
    let hours_spent: Int
    let certifications_achieved: Int
    let streak_days: Int? // Added for dashboard parity
    
    static var empty: LearnerDashboardStats {
        LearnerDashboardStats(courses_enrolled: 0, hours_spent: 0, certifications_achieved: 0, streak_days: 0)
    }
}

// MARK: - Educator Stats
struct CourseEnrollmentCount: Codable {
    let course_title: String
    let count: Int
}

struct DailyEngagement: Codable {
    let day_label: String // e.g., "Mon"
    let active_count: Int
}

struct EducatorDashboardStats: Codable {
    let total_enrollments: Int
    let active_learners: Int
    let top_courses: [CourseEnrollmentCount]
    let engagement_trend: [DailyEngagement]
    
    static var empty: EducatorDashboardStats {
        EducatorDashboardStats(
            total_enrollments: 0,
            active_learners: 0,
            top_courses: [],
            engagement_trend: []
        )
    }
}

// MARK: - Course Reviews
struct CourseReviewData: Identifiable, Codable {
    let id: UUID
    let rating: Int
    let review_text: String?
    let created_at: Date?
    let learner_name: String?
    
    var learnerName: String {
        learner_name ?? "Anonymous Learner"
    }
    
    var reviewText: String? {
        review_text
    }
    
    var formattedDate: String {
        guard let date = created_at else { return "Recent" }
        let now = Date()
        let diff = Calendar.current.dateComponents([.day, .hour, .minute], from: date, to: now)
        
        if let days = diff.day, days > 0 {
            if days == 1 { return "Yesterday" }
            if days > 30 { return date.formatted(date: .abbreviated, time: .omitted) }
            return "\(days)d ago"
        } else if let hours = diff.hour, hours > 0 {
            return "\(hours)h ago"
        } else if let minutes = diff.minute, minutes > 0 {
            return "\(minutes)m ago"
        } else {
            return "Just now"
        }
    }
}

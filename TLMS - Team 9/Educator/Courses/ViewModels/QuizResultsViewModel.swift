
import Foundation
import Combine
import Supabase

class QuizResultsViewModel: ObservableObject {
    @Published var quizTitle: String = ""
    @Published var courseName: String = ""
    
    @Published var studentResults: [EducatorQuizResultModel] = []
    // Combined list to present in UI: includes attempted results and pending (not attempted) learners
    struct StudentResultItem: Identifiable {
        let id: UUID // use learner id when available, otherwise result id
        let learnerId: UUID?
        let name: String?
        let avatarUrl: String?
        let score: Int? // nil = not attempted
        let attempted: Bool
        let resultId: UUID?
    }

    @Published var filteredResults: [StudentResultItem] = []
    @Published var pendingLearners: [StudentResultItem] = []
    @Published var totalEnrolled: Int = 0
    
    // Analytics
    @Published var averageScore: Int = 0
    @Published var averageScoreChange: Int = 0 // Needs historical data, keeping 0 for now
    @Published var gradedCount: Int = 0
    @Published var totalSubmissions: Int = 0
    @Published var pendingCount: Int = 0
    
    @Published var scoreDistribution: [String: Int] = ["F": 0, "D": 0, "C": 0, "B": 0, "A": 0]
    
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    // Filtering
    @Published var showNeedsAttentionOnly: Bool = false {
        didSet {
            filterResults()
        }
    }
    
    let quizId: UUID
    private let quizService = QuizService.shared
    private let client = SupabaseService.shared.client
    
    init(quizId: UUID, quizTitle: String = "", courseName: String = "") {
        self.quizId = quizId
        self.quizTitle = quizTitle
        self.courseName = courseName
        Task {
            await loadData()
        }
    }
    
    @MainActor
    func loadData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let results = try await quizService.fetchQuizResults(quizId: quizId)
            self.studentResults = results
            // Determine course id from results (or fetch quiz metadata)
            var courseId: UUID?
            if let first = results.first { courseId = first.courseId }

            if courseId == nil {
                let quiz = try await quizService.fetchQuiz(id: quizId)
                courseId = quiz.courseId
            }

            // Fetch enrollments for course to compute pending learners
            var enrollmentsCount = 0
            var enrollmentLearners: [UUID: (name: String?, avatar: String?)] = [:]
            if let cid = courseId {
                struct EnrollmentRow: Decodable {
                    let user_id: UUID?
                    let learnerprofiles: LearnerProfileInfo?

                    struct LearnerProfileInfo: Decodable {
                        let id: UUID?
                        let full_name: String?
                        let first_name: String?
                        let last_name: String?
                        let avatar_url: String?
                    }
                }

                let rows: [EnrollmentRow] = try await client
                    .from("course_enrollments")
                    .select("user_id, learnerprofiles(id, full_name, first_name, last_name, avatar_url)")
                    .eq("course_id", value: cid)
                    .execute()
                    .value

                enrollmentsCount = rows.count
                for r in rows {
                    if let uid = r.user_id {
                        let profile = r.learnerprofiles
                        let name = profile?.full_name ?? {
                            if let f = profile?.first_name, let l = profile?.last_name { return "\(f) \(l)" }
                            return profile?.first_name ?? profile?.last_name
                        }()
                        enrollmentLearners[uid] = (name: name, avatar: profile?.avatar_url)
                    }
                }
            }

            self.totalEnrolled = enrollmentsCount

            // Map attempted results into a dictionary by learner id
            let attemptedByLearner: [UUID: EducatorQuizResultModel] = Dictionary(uniqueKeysWithValues: results.map { ($0.learnerId, $0) })

            // Build pending learners list (enrolled but no attempt)
            var pending: [StudentResultItem] = []
            for (learnerId, info) in enrollmentLearners {
                if attemptedByLearner[learnerId] == nil {
                    let item = StudentResultItem(id: learnerId, learnerId: learnerId, name: info.name, avatarUrl: info.avatar, score: nil, attempted: false, resultId: nil)
                    pending.append(item)
                }
            }

            self.pendingLearners = pending

            // Build combined student list: show pending learners first, then attempted students
            var combined: [StudentResultItem] = []
            combined.append(contentsOf: pending)
            for attempt in results {
                let name = attempt.learnerName
                let avatar = attempt.avatarUrl
                let item = StudentResultItem(id: attempt.learnerId, learnerId: attempt.learnerId, name: name, avatarUrl: avatar, score: attempt.score, attempted: true, resultId: attempt.id)
                combined.append(item)
            }

            self.filteredResults = combined

            // Counts
            self.totalSubmissions = results.count
            self.gradedCount = results.count
            self.pendingCount = pending.count
            
            // Populate titles from real joined data if results exist
            if let firstResult = results.first {
                self.quizTitle = firstResult.quizTitle
                self.courseName = firstResult.courseTitle
            }
            
            calculateAnalytics()
            filterResults()
            
            // If titles were missing and no results exist, fetch quiz metadata
              if quizTitle.isEmpty {
                  let quiz = try await quizService.fetchQuiz(id: quizId)
                  self.quizTitle = quiz.title
              }
            
        } catch {
            errorMessage = "Failed to load results: \(error.localizedDescription)"
            print("Error loading results: \(error)")
        }
    }
    
    private func filterResults() {
        // If there was ever a need to filter low scores, keep it as a toggle, but default shows all students
        if showNeedsAttentionOnly {
            filteredResults = filteredResults.filter { ($0.score ?? 0) < 60 }
        }
    }
    
    private func calculateAnalytics() {
        guard !studentResults.isEmpty else {
            averageScore = 0
            scoreDistribution = ["F": 0, "D": 0, "C": 0, "B": 0, "A": 0]
            return
        }
        
        // Only consider attempted results for analytics (includes zero scores)
        let attempts = studentResults
        let totalScore = attempts.reduce(0) { $0 + $1.score }
        averageScore = attempts.isEmpty ? 0 : (totalScore / attempts.count)
        
        // Calculate Distribution
        var distribution: [String: Int] = ["F": 0, "D": 0, "C": 0, "B": 0, "A": 0]
        
        for result in attempts {
            switch result.score {
            case 90...100: distribution["A", default: 0] += 1
            case 80..<90: distribution["B", default: 0] += 1
            case 70..<80: distribution["C", default: 0] += 1
            case 60..<70: distribution["D", default: 0] += 1
            default: distribution["F", default: 0] += 1
            }
        }
        self.scoreDistribution = distribution
    }
    
    // Mock name helper until we have full profile data
    func mockName(for result: EducatorQuizResultModel, index: Int) -> String {
        return result.learnerName ?? "Student \(index + 1)"
    }
}

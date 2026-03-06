
import Foundation
import SwiftUI
import WebKit
import Supabase

struct EnrollPage: View {
    // Course ID to fetch reviews for (optional - uses demo data if nil)
    var courseId: UUID? = nil
    
    // Basic color theme based on the screenshot
    let backgroundColor = Color(red: 0.05, green: 0.07, blue: 0.11) // Very dark navy
    let cardColor = Color(red: 0.11, green: 0.13, blue: 0.18) // Slightly lighter
    let accentColor = Color(red: 0.0, green: 0.76, blue: 0.85) // Cyan
    let warningColor = Color.orange
    let primaryTextColor = Color.white
    let secondaryTextColor = Color.gray

    // Preview (YouTube) state
    @State private var showPreviewSheet = false
    
    // Review data from backend
    @State private var reviews: [CourseReviewData] = []
    @State private var isLoadingReviews = true
    @State private var averageRating: Double = 0.0
    @State private var totalReviewCount: Int = 0
    @State private var ratingDistribution: [Int: Int] = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
    
    private let client = SupabaseService.shared.client

    // You can replace this with any YouTube video id/link you like
    private let youtubeEmbedURL = URL(string: "https://www.youtube.com/embed/dQw4w9WgXcQ")!

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // 1. Video Header
                ZStack {
                    Rectangle()
                        .fill(cardColor)
                        .aspectRatio(16/9, contentMode: .fit)

                    Image(systemName: "play.fill")
                        .font(.system(size: 40))
                        .foregroundColor(accentColor)
                        .padding(20)
                        .background(Circle().stroke(accentColor, lineWidth: 2))
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    // Preview only
                    showPreviewSheet = true
                }

                VStack(alignment: .leading, spacing: 24) {
                    
                    // 2. Tags
                    HStack {
                        Text("UX DESIGN")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.3))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                        
                        Text("BESTSELLER")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.3))
                            .foregroundColor(.orange)
                            .cornerRadius(4)
                    }
                    
                    // 3. Title & Instructor
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Advanced UX Design Principles")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(primaryTextColor)
                        
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Sarah Jenkins")
                                    .font(.headline)
                                    .foregroundColor(primaryTextColor)
                                Text("Senior Product Designer")
                                    .font(.subheadline)
                                    .foregroundColor(secondaryTextColor)
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                                Text("4.8")
                                    .fontWeight(.bold)
                                    .foregroundColor(primaryTextColor)
                                Text("1.2k+ reviews")
                                    .font(.caption)
                                    .foregroundColor(secondaryTextColor)
                            }
                        }
                    }
                    
                    // 4. Course Meta
                    HStack(alignment: .top) {
                        MetaItem(icon: "clock", title: "6h 20m", subtitle: "DURATION", color: accentColor)
                        Spacer()
                        MetaItem(icon: "chart.bar", title: "Intermediate", subtitle: "LEVEL", color: accentColor)
                        Spacer()
                        MetaItem(icon: "checkmark.seal", title: "Included", subtitle: "CERTIFICATE", color: accentColor)
                    }
                    .padding(.vertical)
                    
                    // 5. About
                    VStack(alignment: .leading, spacing: 12) {
                        Text("About this Course")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(primaryTextColor)
                        
                        Text("Master the art of user experience design. Learn to create intuitive and accessible interfaces that delight users. This comprehensive course covers advanced topics including information architecture, interaction design, usability testing, and more. Perfect for designers looking to level up their UX skills.")
                            .font(.body)
                            .foregroundColor(secondaryTextColor)
                            .lineSpacing(4)
                    }
                    
                    // 6. Pricing Card
                    HStack {
                        VStack(alignment: .leading) {
                            Text("TOTAL PRICE")
                                .font(.caption)
                                .foregroundColor(secondaryTextColor)
                            HStack(alignment: .lastTextBaseline) {
                                Text("₹89.99")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(primaryTextColor)
                                Text("$129.00")
                                    .font(.subheadline)
                                    .strikethrough()
                                    .foregroundColor(secondaryTextColor)
                            }
                        }
                        Spacer()
                        Button(action: {
                            // Action
                        }) {
                            Text("Enroll Now")
                                .fontWeight(.bold)
                                .frame(width: 140)
                                .padding()
                                .background(accentColor)
                                .foregroundColor(.black)
                                .cornerRadius(8)
                        }
                        .overlay(
                            Image(systemName: "arrow.right")
                                .foregroundColor(.black)
                                .padding(.leading, 100),
                            alignment: .center
                        )
                    }
                    .padding()
                    .background(cardColor)
                    .cornerRadius(16)
                    
                    // 7. Curriculum
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Curriculum")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(primaryTextColor)
                            Spacer()
                            Text("12 Lessons")
                                .foregroundColor(secondaryTextColor)
                        }
                        
                        // Lessons
                        LessonRow(
                            number: "01",
                            title: "Introduction to UX",
                            duration: "10 mins • Free Preview",
                            isLocked: false,
                            isCompleted: false,
                            cardColor: cardColor,
                            primaryTextColor: primaryTextColor,
                            secondaryTextColor: secondaryTextColor,
                            accentColor: accentColor
                        )
                        
                        LessonRow(
                            number: "02",
                            title: "Wireframing Basics",
                            duration: "45 mins",
                            isLocked: true,
                            isCompleted: false,
                            cardColor: cardColor,
                            primaryTextColor: primaryTextColor,
                            secondaryTextColor: secondaryTextColor,
                            accentColor: accentColor
                        )
                         .onTapGesture {
                             // "Enroll Now CTA shown when locked content is tapped"
                             print("Show Enroll Now CTA")
                         }
                        
                        LessonRow(
                            number: "03",
                            title: "Prototyping & Interaction",
                            duration: "55 mins",
                            isLocked: true,
                            isCompleted: false,
                            cardColor: cardColor,
                            primaryTextColor: primaryTextColor,
                            secondaryTextColor: secondaryTextColor,
                            accentColor: accentColor
                        )
                        
                        Button("VIEW ALL 12 MODULES") {
                            // Action
                        }
                        .font(.caption)
                        .foregroundColor(accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                    }
                    
                    // 8. Reviews
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Learner Reviews")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(primaryTextColor)
                        
                        if isLoadingReviews {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .tint(accentColor)
                                    .padding(.vertical, 40)
                                Spacer()
                            }
                        } else {
                            // Rating Summary Card
                            HStack(spacing: 20) {
                                Spacer()
                                VStack {
                                    Text(String(format: "%.1f", averageRating))
                                        .font(.system(size: 48, weight: .bold))
                                        .foregroundColor(primaryTextColor)
                                    HStack {
                                        ForEach(0..<5) { index in
                                            Image(systemName: index < Int(averageRating.rounded()) ? "star.fill" : "star")
                                                .foregroundColor(.yellow)
                                        }
                                    }
                                    Text("Based on \(totalReviewCount) reviews")
                                        .font(.caption)
                                        .foregroundColor(secondaryTextColor)
                                        .padding(.top, 4)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(cardColor)
                            .cornerRadius(16)
                            
                            // Progress bars (dynamic)
                            VStack(spacing: 8) {
                                ForEach([5, 4, 3, 2, 1], id: \.self) { star in
                                    let count = ratingDistribution[star] ?? 0
                                    let percentage = totalReviewCount > 0 ? CGFloat(count) / CGFloat(totalReviewCount) : 0
                                    ReviewRow(stars: star, percentage: percentage, color: accentColor, primaryTextColor: primaryTextColor)
                                }
                            }
                            
                            // MARK: - Individual Learner Reviews
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("Recent Reviews")
                                        .font(.headline)
                                        .foregroundColor(primaryTextColor)
                                    Spacer()
                                    if reviews.count > 3 {
                                        Button("See All") {
                                            // Action to see all reviews
                                        }
                                        .font(.subheadline)
                                        .foregroundColor(accentColor)
                                    }
                                }
                                .padding(.top, 8)
                                
                                if reviews.isEmpty {
                                    // No reviews yet
                                    VStack(spacing: 12) {
                                        Image(systemName: "star.slash")
                                            .font(.system(size: 40))
                                            .foregroundColor(secondaryTextColor.opacity(0.5))
                                        Text("No reviews yet")
                                            .font(.subheadline)
                                            .foregroundColor(secondaryTextColor)
                                        Text("Be the first to review this course!")
                                            .font(.caption)
                                            .foregroundColor(secondaryTextColor.opacity(0.7))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 30)
                                } else {
                                    // Display actual reviews from database
                                    ForEach(reviews.prefix(5)) { review in
                                        LearnerReviewCard(
                                            name: review.learnerName,
                                            avatar: String(review.learnerName.prefix(1)).uppercased(),
                                            rating: review.rating,
                                            date: review.formattedDate,
                                            reviewText: review.reviewText ?? "No written feedback provided.",
                                            cardColor: cardColor,
                                            primaryTextColor: primaryTextColor,
                                            secondaryTextColor: secondaryTextColor
                                        )
                                    }
                                    
                                    if reviews.count > 5 {
                                        Button {
                                            // Load more reviews
                                        } label: {
                                            Text("Load More Reviews")
                                                .font(.subheadline.bold())
                                                .foregroundColor(accentColor)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 12)
                                                .background(accentColor.opacity(0.1))
                                                .cornerRadius(12)
                                        }
                                        .padding(.top, 8)
                                    }
                                }
                            }
                        }
                    }
                    
                    Spacer(minLength: 50)
                }
                .padding()
            }
            .background(backgroundColor.edgesIgnoringSafeArea(.all))
        }
        .background(backgroundColor.edgesIgnoringSafeArea(.all))
        .navigationBarHidden(true)
        .task {
            await fetchReviews()
        }
        .sheet(isPresented: $showPreviewSheet) {
            VStack(spacing: 12) {
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 44, height: 5)
                    .padding(.top, 8)

                Text("Preview")
                    .font(.headline)
                    .foregroundColor(.white)

                YouTubeWebView(url: youtubeEmbedURL)
                    .frame(height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Text("Preview only")
                    .font(.caption)
                    .foregroundColor(.gray)

                Button("Close") {
                    showPreviewSheet = false
                }
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.white.opacity(0.08))
                .foregroundColor(.white)
                .cornerRadius(12)

                Spacer(minLength: 0)
            }
            .padding()
            .background(backgroundColor.ignoresSafeArea())
            .presentationDetents([.medium])
        }
    }
    
    // MARK: - Fetch Reviews from Backend
    private func fetchReviews() async {
        isLoadingReviews = true
        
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
            
            var query = client
                .from("course_reviews")
                .select("id, rating, review_text, created_at, learnerprofiles(full_name)")
            
            // Filter by course if provided (must be before order)
            if let courseId = courseId {
                query = query.eq("course_id", value: courseId)
            }
            
            let data: [ReviewResponse] = try await query
                .order("created_at", ascending: false)
                .limit(20)
                .execute()
                .value
            
            await MainActor.run {
                // Map to view models
                self.reviews = data.map { item in
                    CourseReviewData(
                        id: item.id,
                        rating: item.rating,
                        review_text: item.review_text,
                        created_at: item.created_at,
                        learner_name: item.learnerprofiles?.full_name
                    )
                }
                
                // Calculate stats
                self.totalReviewCount = self.reviews.count
                
                if !self.reviews.isEmpty {
                    let totalRating = self.reviews.reduce(0) { $0 + $1.rating }
                    self.averageRating = Double(totalRating) / Double(self.reviews.count)
                    
                    // Calculate distribution
                    var distribution: [Int: Int] = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
                    for review in self.reviews {
                        distribution[review.rating, default: 0] += 1
                    }
                    self.ratingDistribution = distribution
                } else {
                    self.averageRating = 0.0
                    self.ratingDistribution = [5: 0, 4: 0, 3: 0, 2: 0, 1: 0]
                }
                
                self.isLoadingReviews = false
            }
            
            print("✅ EnrollPage: Fetched \(self.reviews.count) reviews")
            
        } catch {
            print("⚠️ EnrollPage: Failed to fetch reviews: \(error)")
            await MainActor.run {
                self.reviews = []
                self.isLoadingReviews = false
            }
        }
    }
}


// Helper Views

struct MetaItem: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)
                .padding(12)
                .background(color.opacity(0.1))
                .clipShape(Circle())
            
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .frame(minWidth: 80)
    }
}

struct LessonRow: View {
    let number: String
    let title: String
    let duration: String
    let isLocked: Bool
    let isCompleted: Bool
    let cardColor: Color
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let accentColor: Color
    
    var body: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(cardColor.opacity(0.5))
                    .frame(width: 40, height: 40)
                    // If it were a video playing, we might show play icon or number
                
                if isLocked {
                    Image(systemName: "lock.fill")
                        .foregroundColor(secondaryTextColor)
                } else if isCompleted {
                     Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(accentColor)
                } else {
                    Image(systemName: "play.fill")
                        .foregroundColor(accentColor)
                }
            }
            .padding(10)
            .background(Color.white.opacity(0.05))
            .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("\(number). \(title)")
                    .font(.body)
                    .foregroundColor(primaryTextColor)
                Text(duration)
                    .font(.caption)
                    .foregroundColor(secondaryTextColor)
            }
            
            Spacer()
            
            if !isLocked && !isCompleted {
                 Image(systemName: "checkmark.circle") // Or some indicator
                    .foregroundColor(accentColor)
            }
        }
        .padding()
        .background(cardColor)
        .cornerRadius(12)
    }
}

struct ReviewRow: View {
    let stars: Int
    let percentage: CGFloat
    let color: Color
    let primaryTextColor: Color
    
    var body: some View {
        HStack {
            Text("\(stars)")
                .font(.caption)
                .foregroundColor(primaryTextColor)
                .frame(width: 10)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.2))
                    
                    Capsule()
                        .fill(color)
                        .frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 6)
            
            Text("\(Int(percentage * 100))%")
                .font(.caption)
                .foregroundColor(.gray)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

// MARK: - Learner Review Card
struct LearnerReviewCard: View {
    let name: String
    let avatar: String
    let rating: Int
    let date: String
    let reviewText: String
    let cardColor: Color
    let primaryTextColor: Color
    let secondaryTextColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: Avatar, Name, Rating, Date
            HStack(spacing: 12) {
                // Avatar
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(avatar)
                            .font(.headline.bold())
                            .foregroundColor(.white)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(name)
                        .font(.subheadline.bold())
                        .foregroundColor(primaryTextColor)
                    
                    HStack(spacing: 4) {
                        // Star Rating
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .font(.caption2)
                                .foregroundColor(star <= rating ? .yellow : secondaryTextColor.opacity(0.3))
                        }
                        
                        Text("•")
                            .foregroundColor(secondaryTextColor)
                            .font(.caption2)
                        
                        Text(date)
                            .font(.caption)
                            .foregroundColor(secondaryTextColor)
                    }
                }
                
                Spacer()
            }
            
            // Review Text
            Text(reviewText)
                .font(.subheadline)
                .foregroundColor(secondaryTextColor)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
            
            // Helpful Button
            HStack(spacing: 16) {
                Button {
                    // Mark as helpful
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "hand.thumbsup")
                        Text("Helpful")
                    }
                    .font(.caption)
                    .foregroundColor(secondaryTextColor)
                }
                
                Spacer()
            }
        }
        .padding(16)
        .background(cardColor)
        .cornerRadius(16)
    }
}

struct YouTubeWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        uiView.load(URLRequest(url: url))
    }
}

// MARK: - iOS 17+ SwiftUI Previews

#Preview("Course Detail – Dark") {
    NavigationStack {
        EnrollPage()
    }
    .preferredColorScheme(.dark)
}

#Preview("Course Detail – Light") {
    NavigationStack {
        EnrollPage()
    }
    .preferredColorScheme(.light)
}

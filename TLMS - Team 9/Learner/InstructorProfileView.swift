
import SwiftUI
import Supabase
import Combine

struct InstructorProfileView: View {
    let instructorId: UUID?
    let instructorName: String
    let title: String?
    
    @StateObject private var viewModel = InstructorProfileViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(hex: "#0E1A22"),
                    Color(hex: "#0A141B")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 28) {

                    // MARK: - Header
                    header

                    if viewModel.isLoading {
                        ProgressView()
                            .foregroundColor(.white)
                            .padding(.top, 100)
                    } else {
                        // MARK: - Profile Section
                        profileSection

                        // MARK: - Stats Card
                        statsCard

                        // MARK: - About Section
                        aboutSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            if let id = instructorId {
                viewModel.fetchProfile(educatorId: id)
            }
        }
    }

    // MARK: - Header
    private var header: some View {
        ZStack {
            // Back button on left
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.title3)
                        .foregroundColor(.white)
                }
                Spacer()
            }
            
            // Centered title
            Text("Instructor Profile")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 20)
        .padding(.top, 50)
        .padding(.bottom, 20)
    }

    // MARK: - Profile Section
    private var profileSection: some View {
        VStack(spacing: 16) {

            ZStack {
                // Outer border circle
                Circle()
                    .stroke(Color.blue.opacity(0.35), lineWidth: 6)
                    .frame(width: 130, height: 130)

                // Inner profile circle with initial
                Circle()
                    .fill(Color.blue.opacity(0.3))
                    .frame(width: 118, height: 118)
                    .overlay(
                        Text(String(instructorName.prefix(1)))
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(.white)
                    )
                
                // Verified badge
                Circle()
                    .fill(Color.blue)
                    .frame(width: 32, height: 32)
                    .overlay(
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(.white)
                            .font(.system(size: 15))
                    )
                    .offset(x: 50, y: 50)
            }

            VStack(spacing: 6) {
                Text(viewModel.fetchedName ?? instructorName)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)

                Text(title ?? "Course Instructor")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
    }

    // MARK: - Stats Card
    private var statsCard: some View {
        HStack {
            statItem(
                value: formatNumber(viewModel.profile?.courses_count ?? 0), 
                label: "COURSES"
            )
            divider
            statItem(
                value: formatNumber(viewModel.profile?.learners_count ?? 0), 
                label: "LEARNERS"
            )
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 26)
                .fill(Color.white.opacity(0.06))
        )
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.1))
            .frame(width: 1)
    }

    private func statItem(
        value: String,
        label: String,
        icon: String? = nil,
        iconColor: Color = .white
    ) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)

                if let icon {
                    Image(systemName: icon)
                        .foregroundColor(iconColor)
                        .font(.footnote)
                }
            }

            Text(label)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - About Section
    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            let firstName = (viewModel.fetchedName ?? instructorName).components(separatedBy: " ").first ?? "Instructor"
            
            Text("About \(firstName)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)

            Text(viewModel.profile?.bio ?? "No biography available for this instructor.")
                .foregroundColor(.gray)
                .font(.subheadline)
                .lineSpacing(4)
        }
    }
    
    private var defaultBio: String {
        """
\(instructorName) is an experienced educator with a passion for teaching and mentoring learners. With years of industry experience, they bring practical knowledge and real-world insights to every course.

Their teaching style focuses on hands-on learning and helping learners achieve their career goals through comprehensive, engaging content.
"""
    }
    
    // Helper to format large numbers  
    private func formatNumber(_ count: Int) -> String {
        if count >= 1000 {
            let thousands = Double(count) / 1000.0
            return String(format: "%.1fk", thousands)
        }
        return "\(count)"
    }
}


// MARK: - ViewModel
@MainActor
class InstructorProfileViewModel: ObservableObject {
    @Published var profile: InstructorProfileData?
    @Published var fetchedName: String?
    @Published var isLoading = false
    
    private let client = SupabaseService.shared.client
    
    func fetchProfile(educatorId: UUID) {
        isLoading = true
        
        Task {
            do {
                // Join query
                struct JoinedResponse: Decodable {
                    let first_name: String
                    let last_name: String?
                    let educator_profiles: [InstructorProfileData]?
                }

                let response: JoinedResponse = try await client
                    .from("learnerprofiles")
                    .select("first_name, last_name, educator_profiles(id, bio, courses_count, students_count)")
                    .eq("id", value: educatorId)
                    .single()
                    .execute()
                    .value
                
                await MainActor.run {
                    self.fetchedName = "\(response.first_name) \(response.last_name ?? "")"
                    self.profile = response.educator_profiles?.first
                    self.isLoading = false
                }
                print("✅ Fetched joined educator profile for: \(response.first_name)")
            } catch {
                print("⚠️ Failed to fetch educator profile: \(error)")
                // Fallback to anonymous if fully missing, but we keep the initial name passed from view
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
    }
}

// MARK: - Model
struct InstructorProfileData: Codable {
    let id: UUID
    let bio: String?
    let courses_count: Int
    let learners_count: Int

    enum CodingKeys: String, CodingKey {
        case id
        case bio
        case courses_count
        case learners_count = "students_count"
    }
}

#Preview {
    InstructorProfileView(
        instructorId: nil,
        instructorName: "Sarah Jenkins",
        title: "Senior Product Designer & Educator"
    )
}

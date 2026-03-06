

import SwiftUI

struct CertificateView: View {
    @EnvironmentObject var themeManager: ThemeManager
    // MARK: - Properties
    let courseTitle: String
    let courseId: UUID
    let instructorName: String
    let completionDate: Date
    
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = CertificateViewModel()
    
    // MARK: - Body
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color(hex: "1a1a2e"), Color(hex: "16213e")],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header for sheet presentation (only visible if not pushed)
                HStack {
                    Text("Your Certificate")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(20)
                }
                .padding()
                .background(Color(hex: "1a1a2e")) // Match top gradient color

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        Spacer(minLength: 20)

                        // Certificate Card (Design 1)
                        CertificateCard(
                            userName: viewModel.userName,
                            courseTitle: courseTitle,
                            completionDate: completionDate,
                            instructorName: instructorName
                        )
                        .padding(.horizontal, 24)

                        // Download Button (Design 1)
                        Button(action: {
                            print("📥 CertificateView: Download button tapped")
                            viewModel.statusMessage = "Generating certificate..."
                            viewModel.isError = false
                            viewModel.isSaving = true
                            
                            // Ensure we capture the current state of the card
                            let cardToRender = CertificateCard(
                                userName: viewModel.userName,
                                courseTitle: courseTitle,
                                completionDate: completionDate,
                                instructorName: instructorName
                            )
                            .frame(width: 800, height: 600)
                            
                            // ImageRenderer should be used on the main thread
                            let renderer = ImageRenderer(content: cardToRender)
                            renderer.scale = 3.0
                            
                            if let image = renderer.uiImage {
                                print("📸 CertificateView: Successfully generated image (\(image.size.width)x\(image.size.height))")
                                viewModel.saveCertificateToPhotos(image: image)
                            } else {
                                print("❌ CertificateView: Failed to generate image from renderer")
                                viewModel.statusMessage = "Failed to generate image"
                                viewModel.isError = true
                                viewModel.isSaving = false
                            }
                        }) {
                            HStack(spacing: 12) {
                                if viewModel.isSaving {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "arrow.down.circle.fill")
                                    Text("Download Certificate")
                                }
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .background(Color(hex: "00bcd4")) // Vibrant Cyan
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal, 24)
                        .disabled(viewModel.isSaving)

                        // Share & Print Buttons (Image Reference)
                        HStack(spacing: 16) {
                            CertificateSecondaryButton(title: "Share", icon: "square.and.arrow.up") {
                                // Logic for share
                                let cardToRender = CertificateCard(
                                    userName: viewModel.userName,
                                    courseTitle: courseTitle,
                                    completionDate: completionDate,
                                    instructorName: instructorName
                                )
                                .frame(width: 800, height: 600)
                                let renderer = ImageRenderer(content: cardToRender)
                                renderer.scale = 3.0
                                if let image = renderer.uiImage {
                                    viewModel.shareCertificate(image: image)
                                }
                            }
                            
                            CertificateSecondaryButton(title: "Print", icon: "printer") {
                                // Render and then print
                                let cardToRender = CertificateCard(
                                    userName: viewModel.userName,
                                    courseTitle: courseTitle,
                                    completionDate: completionDate,
                                    instructorName: instructorName
                                )
                                .frame(width: 800, height: 600)
                                let renderer = ImageRenderer(content: cardToRender)
                                renderer.scale = 3.0
                                if let image = renderer.uiImage {
                                    viewModel.printCertificate(image: image)
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        // Certificate Details Section (Image Reference)
                        CertificateDetails(
                            userName: viewModel.userName,
                            courseId: courseId,
                            completionDate: completionDate
                        )
                        .padding(.horizontal, 24)

                        if let message = viewModel.statusMessage {
                            Text(message)
                                .font(.caption)
                                .foregroundColor(viewModel.isError ? .red : .green)
                                .padding()
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            print("📜 CertificateView: Appearing for \(courseTitle)")
        }
        .task {
            await viewModel.loadUserProfile()
        }
    }
}

// MARK: - Certificate Card
struct CertificateCard: View {
    let userName: String
    let courseTitle: String
    let completionDate: Date
    let instructorName: String
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: completionDate)
    }
    
    var body: some View {
        VStack(spacing: 24) {
            // Gold Seal Icon
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 60))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.yellow, .orange],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.3), radius: 5)
            
            Text("CERTIFICATE OF COMPLETION")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.6))
                .tracking(2)
            
            VStack(spacing: 8) {
                Text("This certifies that")
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.8))
                
                Text(userName.isEmpty ? "Student Name" : userName)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 8) {
                Text("has successfully completed")
                    .font(.system(size: 16))
                    .foregroundColor(.white.opacity(0.8))
                
                Text(courseTitle)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Color(hex: "00bcd4")) // Cyan for course title
                    .multilineTextAlignment(.center)
            }
            
            VStack(spacing: 4) {
                Text("Completed on")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.6))
                Text(formattedDate)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(hex: "1C1C1E")) // Dark background for card
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(
                    LinearGradient(
                        colors: [.yellow.opacity(0.8), .orange.opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
        )
        .shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 10)
    }
}

// MARK: - Certificate Details
struct CertificateDetails: View {
    @EnvironmentObject var themeManager: ThemeManager
    let userName: String
    let courseId: UUID
    let completionDate: Date
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM dd, yyyy"
        return formatter.string(from: completionDate)
    }
    
    private var shortCourseId: String {
        String(courseId.uuidString.prefix(8)).uppercased()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Certificate Details", systemImage: "info.circle")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 12) {
                CertificateDetailRow(title: "Recipient", value: userName)
                Divider().background(Color.white.opacity(0.1))
                CertificateDetailRow(title: "Course ID", value: shortCourseId)
                Divider().background(Color.white.opacity(0.1))
                CertificateDetailRow(title: "Issue Date", value: formattedDate)
            }
            .padding(.top, 4)

            Text("This certificate verifies that the student has completed all required modules and passed the final assessment.")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))
                .padding(.top, 8)
        }
        .padding(20)
        .background(Color(hex: "1C1C1E")) // Match Card Background
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.05), lineWidth: 1)
        )
    }
}

// MARK: - Reusable Components
struct CertificateSecondaryButton: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 16, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(hex: "1C1C1E")) // Match Details Card
                .foregroundColor(.white)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.05), lineWidth: 1)
                )
        }
    }
}

struct CertificateDetailRow: View {
    @EnvironmentObject var themeManager: ThemeManager
    let title: String
    let value: String
    var mono: Bool = false

    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.white.opacity(0.6))
                .font(.system(size: 14))
            Spacer()
            Text(value)
                .foregroundColor(.white)
                .font(.system(size: 14, weight: .medium))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        CertificateView(
            courseTitle: "Advanced UX Design",
            courseId: UUID(),
            instructorName: "Sarah Jenkins",
            completionDate: Date()
        )
    }
}

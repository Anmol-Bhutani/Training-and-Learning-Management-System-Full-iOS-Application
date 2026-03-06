

import SwiftUI

struct SubmitReviewView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    
    let courseId: UUID
    let courseTitle: String
    
    @State private var rating: Int = 0
    @State private var reviewText: String = ""
    @State private var isSubmitting: Bool = false
    @State private var errorMessage: String?
    @State private var hasSubmitted: Bool = false
    
    var body: some View {
        NavigationView {
            ZStack {
                themeManager.colors.background.ignoresSafeArea()
                
                if hasSubmitted {
                    successView
                } else {
                    formView
                }
            }
            .navigationTitle("Write a Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(themeManager.colors.textPrimary)
                }
            }
        }
    }
    
    private var formView: some View {
        ScrollView {
            VStack(spacing: 32) {
                // Course Info
                VStack(spacing: 8) {
                    Text(courseTitle)
                        .font(.title2.bold())
                        .foregroundColor(themeManager.colors.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    Text("How was your experience?")
                        .font(.subheadline)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                .padding(.top, 20)
                
                // Star Rating
                VStack(spacing: 16) {
                    Text("Your Rating")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    HStack(spacing: 12) {
                        ForEach(1...5, id: \.self) { index in
                            Image(systemName: index <= rating ? "star.fill" : "star")
                                .font(.system(size: 36))
                                .foregroundColor(index <= rating ? .yellow : themeManager.colors.textMuted)
                                .onTapGesture {
                                    withAnimation(.spring()) {
                                        rating = index
                                    }
                                }
                        }
                    }
                }
                
                // Review Text
                VStack(alignment: .leading, spacing: 12) {
                    Text("Review Details")
                        .font(.headline)
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    TextEditor(text: $reviewText)
                        .frame(height: 150)
                        .padding(12)
                        .background(themeManager.colors.cardBackground)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(themeManager.colors.borderColor, lineWidth: 1)
                        )
                        .foregroundColor(themeManager.colors.textPrimary)
                    
                    Text("Optional: Share what you liked or what could be improved.")
                        .font(.caption)
                        .foregroundColor(themeManager.colors.textSecondary)
                }
                
                if let error = errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                }
                
                // Submit Button
                Button(action: submitReview) {
                    if isSubmitting {
                        ProgressView().tint(.white)
                    } else {
                        Text("Submit Review")
                            .bold()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(rating == 0 ? themeManager.colors.textMuted : themeManager.colors.accentBlue)
                .foregroundColor(.white)
                .cornerRadius(27)
                .disabled(rating == 0 || isSubmitting)
                
                Spacer(minLength: 40)
            }
            .padding(24)
        }
    }
    
    private var successView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(themeManager.colors.statusSuccess.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(themeManager.colors.statusSuccess)
            }
            
            VStack(spacing: 8) {
                Text("Thank You!")
                    .font(.title.bold())
                    .foregroundColor(themeManager.colors.textPrimary)
                
                Text("Your review has been submitted successfully.")
                    .font(.subheadline)
                    .foregroundColor(themeManager.colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Button("Done") {
                dismiss()
            }
            .font(.headline)
            .foregroundColor(themeManager.colors.accentBlue)
            .padding(.top, 20)
        }
        .padding(40)
    }
    
    private func submitReview() {
        isSubmitting = true
        errorMessage = nil
        
        Task {
            do {
                try await ReviewService.shared.submitReview(
                    courseId: courseId,
                    rating: rating,
                    reviewText: reviewText.isEmpty ? nil : reviewText
                )
                
                withAnimation {
                    hasSubmitted = true
                }
            } catch {
                errorMessage = "Failed to submit review: \(error.localizedDescription)"
                isSubmitting = false
            }
        }
    }
}

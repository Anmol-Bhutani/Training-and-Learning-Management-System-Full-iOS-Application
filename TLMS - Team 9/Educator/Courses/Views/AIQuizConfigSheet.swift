

import SwiftUI

struct AIQuizConfigSheet: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.dismiss) private var dismiss
    
    // Config State
    @State private var totalQuestions: Int = 5
    @State private var mcqCount: Int = 3
    @State private var trueFalseCount: Int = 2
    
    // Logic
    var onGenerate: (AIQuizConfig) -> Void
    
    var body: some View {
        ZStack {
            themeManager.colors.background.ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Handle
                Capsule()
                    .fill(themeManager.colors.textPrimary.opacity(0.1))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)
                
                Text("AI Quiz Settings")
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Description
                        Text("Configure the parameters for the AI to generate your quiz from the module's PDF content.")
                            .font(.footnote)
                            .foregroundColor(themeManager.colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        // Total Questions
                        configRow(title: "Total Questions", value: $totalQuestions, range: 1...20)
                        
                        Divider().background(themeManager.colors.borderColor)
                        
                        // Breakdown
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Structure")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(themeManager.colors.textMuted)
                            
                            configRow(title: "Multiple Choice", value: $mcqCount, range: 0...totalQuestions)
                            configRow(title: "True / False", value: $trueFalseCount, range: 0...totalQuestions)
                        }
                        
                        // Warning if breakdown doesn't match total
                        if mcqCount + trueFalseCount != totalQuestions {
                             Text("⚠️ Counts must equal Total (\(mcqCount + trueFalseCount)/\(totalQuestions))")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(24)
                }
                
                // Button
                Button(action: {
                    let config = AIQuizConfig(
                        mcqCount: mcqCount,
                        trueFalseCount: trueFalseCount
                    )

                    onGenerate(config)
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "sparkles")
                        Text("Generate Quiz")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isValid ? themeManager.colors.accentBlue : themeManager.colors.inputBackground)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(!isValid)
                .padding(24)
            }
        }
        .presentationDetents([.fraction(0.6)])
        .presentationCornerRadius(24)
    }
    
    private var isValid: Bool {
        return mcqCount + trueFalseCount == totalQuestions
    }
    
    private func configRow(title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(themeManager.colors.textPrimary)
            
            Spacer()
            
            HStack(spacing: 12) {
                Button(action: { if value.wrappedValue > range.lowerBound { value.wrappedValue -= 1 } }) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundColor(themeManager.colors.textMuted)
                        .font(.title3)
                }
                
                Text("\(value.wrappedValue)")
                    .font(.headline)
                    .foregroundColor(themeManager.colors.textPrimary)
                    .frame(minWidth: 20)
                
                Button(action: { if value.wrappedValue < range.upperBound { value.wrappedValue += 1 } }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(themeManager.colors.accentBlue)
                        .font(.title3)
                }
            }
        }
        .padding()
        .background(themeManager.colors.inputBackground)
        .cornerRadius(12)
    }
}

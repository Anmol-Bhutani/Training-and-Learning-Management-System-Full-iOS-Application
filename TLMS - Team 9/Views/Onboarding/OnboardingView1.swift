

import SwiftUI

struct OnboardingView1: View {

    @State private var currentPage: Int = 1
    @State private var hasAppeared: Bool = false

    // Navigate via parent NavigationStack
    let goToNext: () -> Void
    let skipToEnd: () -> Void

    private enum DS {
        static let primaryText = Color.white
        static let secondaryText = Color.white.opacity(0.65)
        static let accentBlue = Color(red: 0x18 / 255, green: 0x8F / 255, blue: 0xE8 / 255)
        static let inactiveDot = Color.white.opacity(0.25)
        static let cardBG = Color(red: 0.12, green: 0.16, blue: 0.22)
        static let green = Color(red: 0.18, green: 0.75, blue: 0.45)
    }

    var body: some View {
        ZStack {

            // MARK: - Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.10, blue: 0.14),
                    Color(red: 0.03, green: 0.06, blue: 0.09)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {

                // MARK: - Top Bar
                HStack {
                    Spacer()
                    Button("Skip") {
                        skipToEnd()
                    }
                    .font(.system(.title3, design: .rounded, weight: .medium))
                    .foregroundStyle(DS.secondaryText)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : -10)
                    .animation(.spring(response: 0.7, dampingFraction: 0.9).delay(0.05), value: hasAppeared)
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Spacer(minLength: 20)

                // MARK: - IMAGE WITH OVERLAYS
                ZStack {

                    // Image
                    Image("onboarding_learning1")
                        .resizable()
                        .scaledToFill()
                        .frame(height: 300)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 30))
                        .shadow(color: .black.opacity(0.6), radius: 24, y: 14)

                    // Quiz Passed Badge
                    VStack {
                        HStack {
                            Spacer()
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(DS.green)
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.white)
                                            .font(.system(size: 14, weight: .bold))
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Quiz Passed!")
                                        .font(.subheadline.bold())
                                        .foregroundColor(.white)
                                    Text("Score: 100%")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.7))
                                }
                            }
                            .padding(12)
                            .background(DS.cardBG)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        Spacer()
                    }
                    .padding(14)

                    // New Task Chip
                    VStack {
                        Spacer()
                        HStack {
                            HStack(spacing: 8) {
                                Image(systemName: "doc.text.fill")
                                    .foregroundColor(.orange)
                                Text("New Task")
                                    .foregroundColor(.white)
                                    .font(.caption.bold())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(DS.cardBG)
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                            Spacer()
                        }
                        .padding(.leading, 14)
                        .padding(.bottom, 90)
                    }

                    // Course Progress Card
                    VStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 10) {

                            HStack(spacing: 12) {
                                Circle()
                                    .fill(DS.accentBlue)
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Text("JS")
                                            .foregroundColor(.white)
                                            .font(.caption.bold())
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Advanced Javascript")
                                        .foregroundColor(.white)
                                        .font(.subheadline.bold())
                                    Text("Lesson 3: Async/Await")
                                        .foregroundColor(.white.opacity(0.6))
                                        .font(.caption)
                                }
                            }

                            ProgressView(value: 0.35)
                                .tint(DS.accentBlue)

                            HStack {
                                Text("04:20")
                                Spacer()
                                Text("12:45")
                            }
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.6))
                        }
                        .padding(14)
                        .background(DS.cardBG)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .padding(.horizontal, 14)
                        .padding(.bottom, 12)
                    }
                }
                .padding(.horizontal, 18)
                .scaleEffect(hasAppeared ? 1 : 0.96)
                .opacity(hasAppeared ? 1 : 0)
                .offset(y: hasAppeared ? 0 : 14)
                .animation(.spring(response: 0.85, dampingFraction: 0.9).delay(0.12), value: hasAppeared)

                Spacer(minLength: 36)

                // MARK: - Text
                VStack(spacing: 18) {
                    Text("Master New Skills")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("""
                    Access high-quality video lessons,
                    interactive quizzes, and assignments
                    anytime, anywhere.
                    """)
                    .font(.system(size: 18))
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 28)
                }
                .opacity(hasAppeared ? 1 : 0)
                .offset(y: hasAppeared ? 0 : 18)
                .animation(.spring(response: 0.75, dampingFraction: 0.92).delay(0.22), value: hasAppeared)

                Spacer(minLength: 28)

                // MARK: - Page Dots
                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { index in
                        if index == currentPage {
                            Capsule()
                                .fill(DS.accentBlue)
                                .frame(width: 44, height: 10)
                        } else {
                            Circle()
                                .fill(DS.inactiveDot)
                                .frame(width: 10, height: 10)
                        }
                    }
                }
                .opacity(hasAppeared ? 1 : 0)
                .animation(.easeInOut(duration: 0.25).delay(0.30), value: hasAppeared)

                Spacer(minLength: 32)

                // MARK: - Button
                Button {
                    goToNext()
                } label: {
                    HStack {
                        Spacer()
                        Text("Next")
                            .font(.headline)
                        Image(systemName: "arrow.right")
                        Spacer()
                    }
                    .foregroundColor(.white)
                    .frame(height: 58)
                    .background(DS.accentBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                }
                .padding(.horizontal, 24)
                .scaleEffect(hasAppeared ? 1 : 0.92)
                .opacity(hasAppeared ? 1 : 0)
                .offset(y: hasAppeared ? 0 : 22)
                .animation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.32), value: hasAppeared)

                Spacer(minLength: 24)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            guard !hasAppeared else { return }
            hasAppeared = true
        }
    }
}

#Preview {
    NavigationStack {
        OnboardingView1(
            goToNext: {},
            skipToEnd: {}
        )
    }
    .preferredColorScheme(.dark)
}

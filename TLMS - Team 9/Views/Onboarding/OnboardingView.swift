

import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var currentPage: Int = 0
    @State private var path: [Route] = []
    @State private var hasAppeared: Bool = false

    private enum DS {
        static let background = Color(red: 0x10 / 255, green: 0x1A / 255, blue: 0x22 / 255)
        static let primaryText = Color.white
        static let secondaryText = Color.white.opacity(0.65)
        static let accentBlue = Color(red: 0x13 / 255, green: 0x92 / 255, blue: 0xEC / 255)
        static let inactiveDot = Color.white.opacity(0.25)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                DS.background.ignoresSafeArea()

                VStack(spacing: 0) {

                    // MARK: - Top Bar
                    HStack {
                        Spacer()
                        Button("Skip") {
                            hasCompletedOnboarding = true
                            path.append(.onboarding3)
                        }
                        .font(.system(.title3, design: .rounded, weight: .medium))
                        .foregroundStyle(DS.secondaryText)
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : -10)
                        .animation(.spring(response: 0.7, dampingFraction: 0.9).delay(0.05), value: hasAppeared)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 12)

                    Spacer(minLength: 26)

                    // MARK: - Hero Image
                    heroImage
                        .scaleEffect(hasAppeared ? 1 : 0.96)
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : 14)
                        .animation(.spring(response: 0.85, dampingFraction: 0.9).delay(0.12), value: hasAppeared)

                    Spacer(minLength: 34)

                    // MARK: - Title & Subtitle
                    VStack(spacing: 18) {
                        Text("Unlock Your Potential")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundStyle(DS.primaryText)
                            .multilineTextAlignment(.center)

                        Text("Browse our extensive catalog and find the perfect course to start your learning journey today.")
                            .font(.system(size: 18, weight: .regular, design: .rounded))
                            .foregroundStyle(DS.secondaryText)
                            .multilineTextAlignment(.center)
                            .lineSpacing(6)
                            .padding(.horizontal, 22)
                    }
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 18)
                    .animation(.spring(response: 0.75, dampingFraction: 0.92).delay(0.22), value: hasAppeared)

                    Spacer(minLength: 32)

                    // MARK: - Page Indicator
                    HStack(spacing: 14) {
                        ForEach(0..<4, id: \.self) { index in
                            if index == currentPage {
                                Capsule()
                                    .fill(DS.accentBlue)
                                    .frame(width: 42, height: 9)
                            } else {
                                Circle()
                                    .fill(DS.inactiveDot)
                                    .frame(width: 9, height: 9)
                            }
                        }
                    }
                    .opacity(hasAppeared ? 1 : 0)
                    .animation(.easeInOut(duration: 0.25).delay(0.30), value: hasAppeared)

                    Spacer(minLength: 28)

                    // MARK: - CTA
                    Button {
                        path.append(.onboarding1)
                    } label: {
                        HStack {
                            Spacer()
                            Text("Next")
                                .font(.system(.headline, design: .rounded, weight: .semibold))
                            Image(systemName: "arrow.right")
                            Spacer()
                        }
                        .foregroundStyle(.white)
                        .frame(height: 54)
                        .background(DS.accentBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .black.opacity(0.45), radius: 14, x: 0, y: 8)
                    }
                    .padding(.horizontal, 22)
                    .scaleEffect(hasAppeared ? 1 : 0.92)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 22)
                    .animation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.32), value: hasAppeared)

                    Spacer(minLength: 22)
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                guard !hasAppeared else { return }
                hasAppeared = true
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .onboarding1:
                    OnboardingView1(
                        goToNext: { path.append(.onboarding2) },
                        skipToEnd: { path.append(.onboarding3) }
                    )
                    .navigationBarBackButtonHidden(true)

                case .onboarding2:
                    OnboardingView2(
                        goToNext: { path.append(.onboarding3) },
                        skipToEnd: { path.append(.onboarding3) }
                    )
                    .navigationBarBackButtonHidden(true)
                    
                case .onboarding3:
                    OnboardingView3()
                        .navigationBarBackButtonHidden(true)

                case .onboarding4:
                     // Placeholder if needed
                     EmptyView()

                case .onboardingComplete:
                    OnboardingCompleteView()
                        .navigationBarBackButtonHidden(true)

                case .createAccount:
                    CreateAccountView()
                        .navigationBarBackButtonHidden(true)

                case .login:
                    LoginView()
                        .navigationBarBackButtonHidden(true)

                case .forgotPassword:
                    ForgotPasswordView()
                        .navigationBarBackButtonHidden(true)

                case .signup:
                    CreateAccountView()
                        .navigationBarBackButtonHidden(true)

                case .otpVerification:
                    // OTP requires LoginViewModel, will be handled differently
                    EmptyView()
                }
            }
        }
    }

    // MARK: - Hero Image View
    private var heroImage: some View {
        Image("onboarding_reference")
            .resizable()
            .scaledToFill()
            .frame(maxWidth: .infinity)
            .frame(height: 360)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.45),
                        Color.clear
                    ],
                    startPoint: .bottom,
                    endPoint: .center
                )
            )
            .shadow(color: .black.opacity(0.55), radius: 22, x: 0, y: 14)
            .padding(.horizontal, 16)
    }
}

struct OnboardingCompleteView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.10, blue: 0.14),
                    Color(red: 0.03, green: 0.06, blue: 0.09)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Text("Onboarding Complete")
                .font(.system(.title2, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}

#Preview {
    OnboardingView()
        .preferredColorScheme(.dark)
}

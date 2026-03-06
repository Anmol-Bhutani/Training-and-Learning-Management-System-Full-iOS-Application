

import SwiftUI

struct OnboardingView3: View {

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    
    // MARK: - Theme Colors
    private let bgTop = Color(red: 0.06, green: 0.18, blue: 0.28)
    private let bgBottom = Color(red: 0.03, green: 0.07, blue: 0.11)
    private let primaryBlue = Color(red: 0.08, green: 0.57, blue: 0.93)

    var body: some View {
        ZStack {
            // MARK: - Background
            LinearGradient(
                gradient: Gradient(colors: [bgTop, bgBottom]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {

                Spacer(minLength: 24)

                // MARK: - Image
                Image("onboarding_learning4")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 320)
                    .shadow(radius: 30)

                // MARK: - Title & Description
                VStack(spacing: 12) {
                    Text("Join Our Learning\nCommunity")
                        .font(.system(size: 32, weight: .bold))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white)

                    Text(
                        "Choose your path to get started. Are you here to learn new skills or share your knowledge?"
                    )
                        .font(.system(size: 16))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.horizontal, 20)
                }

                Spacer()

                // MARK: - Create Learner Account
                NavigationLink(value: Route.createAccount) {
                    HStack(spacing: 10) {
                        Image(systemName: "graduationcap.fill")
                        Text("Create Learner Account")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(primaryBlue)
                    .foregroundColor(.white)
                    .cornerRadius(16)
                }

                // MARK: - Login
                NavigationLink(value: Route.login) {
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .foregroundColor(.white.opacity(0.7))
                        Text("Log In")
                            .foregroundColor(primaryBlue)
                            .fontWeight(.bold)
                    }
                }
                .padding(.top, 4)

                Spacer(minLength: 16)
            }
            .padding(.horizontal, 24)
        }
    }
}

#Preview {
    OnboardingView3()
}

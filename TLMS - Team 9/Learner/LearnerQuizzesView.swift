

import SwiftUI

struct LearnerQuizzesView: View {
    @EnvironmentObject var themeManager: ThemeManager
    let quizzes: [LearnerQuizResult]
    
    var body: some View {
        ZStack {
            themeManager.colors.dashboardBackground
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    RecentQuizzesView(quizzes: quizzes)
                        .padding(.top)
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Quiz Results")
        .navigationBarTitleDisplayMode(.inline)
    }
}

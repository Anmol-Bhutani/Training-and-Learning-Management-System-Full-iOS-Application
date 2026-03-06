import SwiftUI

struct CommunityEmptyView: View {
    var action: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 50))
                .foregroundColor(.gray)
            
            Text("No Groups Added Yet")
                .font(.title2)
                .fontWeight(.bold)
            Text("Connect with other educators and learners. Find your tribe or start leading one today.")
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .foregroundColor(.secondary)
            
            PrimaryButton(title: "Create a Group", action: action)
        }
        .padding()
    }
}

struct PrimaryButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(10)
        }
    }
}

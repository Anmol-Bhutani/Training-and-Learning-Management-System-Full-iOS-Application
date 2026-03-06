import SwiftUI

struct AssistantFloatingButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.black)
                    .frame(width: 56, height: 56)
                    .shadow(color: Color.black.opacity(0.4), radius: 8, x: 0, y: 4)
                
                Image(systemName: "sparkles")
                    .foregroundColor(.gray)
                    .font(.title3.bold())
            }
        }
        .padding(.trailing, 20)
        .padding(.bottom, 100) // Position above tab bar
    }
}

// Extension to easily overlay the assistant on any view
extension View {
    func siriAssistant(isPresented: Binding<Bool>, viewModel: AssistantOverlayViewModel) -> some View {
        ZStack {
            self
            
            if isPresented.wrappedValue {
                AssistantOverlayView(viewModel: viewModel, isPresented: isPresented)
            }
        }
    }
}

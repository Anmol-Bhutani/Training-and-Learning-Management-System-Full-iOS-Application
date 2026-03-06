import SwiftUI

struct AssistantOverlayView: View {
    @ObservedObject var viewModel: AssistantOverlayViewModel
    @Binding var isPresented: Bool
    
    init(viewModel: AssistantOverlayViewModel, isPresented: Binding<Bool>) {
        self.viewModel = viewModel
        self._isPresented = isPresented
    }
    
    @State private var pulseAmount: CGFloat = 1.0
    
    var body: some View {
        ZStack {
            // Dark Blur Background
            Rectangle()
                .fill(Color.black.opacity(0.6))
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }
            
            VStack {
                Spacer()
                
                // Content Card
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(AppColors.accentBlue)
                            .font(.title3)
                        
                        Text("Siri Assistant")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        Button(action: { isPresented = false }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white.opacity(0.3))
                                .font(.title3)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Display Area
                    VStack(alignment: .leading, spacing: 12) {
                        if viewModel.isProcessing {
                            ProgressView()
                                .tint(AppColors.accentBlue)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                        } else if viewModel.isListening {
                            // Real-time transcript
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Listening...")
                                    .font(.caption)
                                    .foregroundColor(AppColors.accentBlue)
                                
                                Text(viewModel.speechManager.transcript.isEmpty ? "Say something..." : viewModel.speechManager.transcript)
                                    .font(.body)
                                    .foregroundColor(.white.opacity(0.8))
                                    .italic()
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            HStack(alignment: .top, spacing: 12) {
                                ScrollView {
                                    Text(viewModel.lastResponse)
                                        .font(.body)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                                        .id(viewModel.lastResponse)
                                }
                                .frame(maxHeight: 300)
                                
                                Button(action: {
                                    if viewModel.voiceManager.isSpeaking {
                                        viewModel.voiceManager.stop()
                                    } else {
                                        viewModel.voiceManager.speak(viewModel.lastResponse)
                                    }
                                }) {
                                    Image(systemName: viewModel.voiceManager.isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.3")
                                        .foregroundColor(AppColors.accentBlue)
                                        .font(.title3)
                                }
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white.opacity(0.05))
                    )
                    
                    // Voice Pulse Indicator
                    ZStack {
                        if viewModel.isListening {
                            Circle()
                                .fill(AppColors.accentBlue.opacity(0.3))
                                .frame(width: 80, height: 80)
                                .scaleEffect(pulseAmount)
                                .opacity(2 - Double(pulseAmount))
                                .onAppear {
                                    withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: false)) {
                                        pulseAmount = 1.5
                                    }
                                }
                                .onDisappear { pulseAmount = 1.0 }
                        }
                        
                        Button(action: {
                            if viewModel.isListening {
                                viewModel.stopVoiceSession()
                            } else {
                                viewModel.startVoiceSession()
                            }
                        }) {
                            ZStack {
                                Circle()
                                    .fill(viewModel.isListening ? LinearGradient(colors: [.red, .orange], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [Color.black], startPoint: .top, endPoint: .bottom))
                                    .frame(width: 64, height: 64)
                                    .shadow(color: (viewModel.isListening ? Color.red : Color.black).opacity(0.5), radius: 10)
                                
                                Image(systemName: viewModel.isListening ? "stop.fill" : "mic.fill")
                                    .foregroundColor(.gray)
                                    .font(.title2)
                             }
                        }
                    }
                    .padding(.bottom, 10)
                    
                    // Sample Query Buttons
                    if !viewModel.isListening {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(sampleQueries, id: \.self) { query in
                                    Button(action: {
                                        viewModel.processQuery(query)
                                    }) {
                                        Text(query)
                                            .font(.caption)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(Color.white.opacity(0.1))
                                            .clipShape(Capsule())
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical, 30)
                .background(
                    RoundedRectangle(cornerRadius: 32)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 32)
                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
                .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                .padding()
            }
        }
        .onChange(of: viewModel.shouldDismiss) { newValue in
            if newValue {
                withAnimation {
                    isPresented = false
                    viewModel.shouldDismiss = false // Reset for next time
                }
            }
        }
    }
    
    private var sampleQueries: [String] {
        let role = RoleRouter.shared.role
        switch role {
        case .admin:
            return ["Add User", "Pending Courses", "Settings"]
        case .educator:
            return ["My Courses", "Community", "Profile"]
        case .learner:
            return ["Dashboard", "Top Courses", "New Courses", "My Courses", "Profile"]
        default:
            return ["Navigation help"]
        }
    }
}

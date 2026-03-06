
import SwiftUI

struct OTPVerificationView: View {
    @ObservedObject var viewModel: LoginViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var otpCode: String = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        ZStack {
            background
            
            VStack(spacing: 32) {
                header
                
                VStack(spacing: 8) {
                    Text("Verify Email")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                    
                    Text("We've sent an 8-digit code to\n\(viewModel.pendingEmail)")
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                }
                
                otpInputField
                
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(AppColors.statusDanger)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                }
                
                verifyButton
                
                resendButton
                
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
        }
        .navigationBarHidden(true)
        .onAppear {
            isFocused = true
        }
    }
}

private extension OTPVerificationView {
    var background: some View {
        AppColors.primaryGradient
        .ignoresSafeArea()
    }
    
    var header: some View {
        HStack {
            Button {
                viewModel.requiresOTP = false
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(Color.white.opacity(0.06))
                    .clipShape(Circle())
            }
            Spacer()
        }
    }
    
    var otpInputField: some View {
        HStack(spacing: 8) {
            ForEach(0..<8, id: \.self) { index in
                OTPDigitView(digit: getDigit(at: index))
            }
        }
        .overlay {
            TextField("", text: $otpCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($isFocused)
                .onChange(of: otpCode) { newValue in
                    if newValue.count > 8 {
                        otpCode = String(newValue.prefix(8))
                    }
                    if newValue.count == 8 {
                        Task {
                            await viewModel.verifyOTP(code: otpCode)
                        }
                    }
                }
                .opacity(0)
        }
    }
    
    var verifyButton: some View {
        Button {
            Task {
                await viewModel.verifyOTP(code: otpCode)
            }
        } label: {
            if viewModel.isLoading {
                ProgressView()
                    .tint(.white)
            } else {
                Text("Verify & Login")
                    .font(.system(.headline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
            }
        }
        .background(AppColors.accentBlue)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .disabled(otpCode.count < 8 || viewModel.isLoading)
        .opacity(otpCode.count < 8 ? 0.6 : 1.0)
    }
    
    var resendButton: some View {
        Button {
            Task {
                await viewModel.resendOTP()
            }
        } label: {
            Text("Didn't receive code? **Resend**")
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.8))
        }
        .disabled(viewModel.isLoading)
    }
    
    func getDigit(at index: Int) -> String {
        guard index < otpCode.count else { return "" }
        let charIndex = otpCode.index(otpCode.startIndex, offsetBy: index)
        return String(otpCode[charIndex])
    }
}

struct OTPDigitView: View {
    let digit: String
    
    var body: some View {
        Text(digit)
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 40, height: 50)
            .background(AppColors.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(digit.isEmpty ? AppColors.borderColor : AppColors.accentBlue, lineWidth: 1.5)
            }
    }
}

#Preview {
    OTPVerificationView(viewModel: LoginViewModel())
}


import SwiftUI

struct OnboardingView2: View {

    @State private var currentPage = 2
    @State private var progress: Double = 0.75

    @State private var hasAppeared = false
    @State private var cardScale: CGFloat = 0.86
    @State private var cardYOffset: CGFloat = 40
    @State private var cardRotation: Double = 4
    @State private var bgHueRotate = false
    @State private var progressPulse = false

    let goToNext: () -> Void
    let skipToEnd: () -> Void

    private enum DS {
        static let bgTop = Color(red: 0.05, green: 0.10, blue: 0.14)
        static let bgBottom = Color(red: 0.03, green: 0.06, blue: 0.09)
        static let cardBG = Color(red: 0.05, green: 0.09, blue: 0.14)
        static let accent = Color(red: 0.10, green: 0.60, blue: 0.95)
        static let inactiveDot = Color.white.opacity(0.25)
    }

    var body: some View {
        ZStack {

            // MARK: - Background
            LinearGradient(
                colors: [DS.bgTop, DS.bgBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .hueRotation(.degrees(bgHueRotate ? 16 : -8))
            .animation(
                .easeInOut(duration: 6).repeatForever(autoreverses: true),
                value: bgHueRotate
            )
            .ignoresSafeArea()

            VStack {

                // MARK: - Top Bar
                HStack {
                    Spacer()
                    Button("Skip") {
                        skipToEnd()
                    }
                    .font(.system(.title3, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : -10)
                    .animation(
                        .spring(response: 0.7, dampingFraction: 0.9)
                            .delay(0.25),
                        value: hasAppeared
                    )
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                Spacer(minLength: 34)

                // MARK: - Card Stack
                ZStack {

                    // Back Card
                    RoundedRectangle(cornerRadius: 26)
                        .fill(DS.cardBG.opacity(0.7))
                        .frame(width: 260, height: 170)
                        .overlay(
                            Text("CERTIFIED")
                                .font(.caption.bold())
                                .foregroundStyle(.white.opacity(0.35))
                                .padding(),
                            alignment: .bottomTrailing
                        )
                        .rotationEffect(.degrees(-8))
                        .offset(x: 26, y: hasAppeared ? -22 : 10)
                        .opacity(hasAppeared ? 0.7 : 0)
                        .scaleEffect(hasAppeared ? 1 : 0.9)
                        .animation(
                            .spring(response: 0.9, dampingFraction: 0.85)
                                .delay(0.1),
                            value: hasAppeared
                        )

                    // Front Card
                    RoundedRectangle(cornerRadius: 28)
                        .fill(DS.cardBG)
                        .frame(width: 292, height: 202)
                        .overlay(
                            PremiumAnimatedBorder(cornerRadius: 28)
                        )
                        .overlay(progressCard)
                        .scaleEffect(cardScale)
                        .rotation3DEffect(
                            .degrees(cardRotation),
                            axis: (x: 0, y: 1, z: 0),
                            perspective: 0.7
                        )
                        .offset(y: cardYOffset)
                        .shadow(
                            color: DS.accent.opacity(0.45),
                            radius: 22,
                            x: 0,
                            y: 26
                        )
                        .onAppear {
                            guard !hasAppeared else { return }
                            hasAppeared = true
                            bgHueRotate = true

                            withAnimation(
                                .interpolatingSpring(
                                    mass: 0.7,
                                    stiffness: 110,
                                    damping: 14,
                                    initialVelocity: 0.6
                                )
                            ) {
                                cardScale = 1
                                cardYOffset = 0
                                cardRotation = 0
                            }

                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                progressPulse.toggle()
                            }
                        }
                        .modifier(FloatingEffect())
                }

                Spacer(minLength: 44)

                // MARK: - Text
                VStack(spacing: 18) {
                    Text("Visualize Your Success")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared ? 0 : 12)
                        .animation(
                            .spring(response: 0.7, dampingFraction: 0.9)
                                .delay(0.35),
                            value: hasAppeared
                        )

                    Text("""
                    Stay motivated by tracking your daily
                    progress. Collect certificates for every
                    milestone and build a portfolio that
                    stands out.
                    """)
                    .font(.system(size: 18))
                    .foregroundStyle(.white.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .padding(.horizontal, 30)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 18)
                    .animation(
                        .spring(response: 0.7, dampingFraction: 0.95)
                            .delay(0.45),
                        value: hasAppeared
                    )
                }

                Spacer(minLength: 30)

                // MARK: - Page Indicator
                HStack(spacing: 14) {
                    ForEach(0..<4, id: \.self) { index in
                        if index == currentPage {
                            Capsule()
                                .fill(DS.accent)
                                .frame(width: 44, height: 10)
                                .scaleEffect(hasAppeared ? 1 : 0.6)
                                .opacity(hasAppeared ? 1 : 0)
                                .animation(
                                    .spring(response: 0.6, dampingFraction: 0.85)
                                        .delay(0.6),
                                    value: hasAppeared
                                )
                        } else {
                            Circle()
                                .fill(DS.inactiveDot)
                                .frame(width: 10, height: 10)
                                .opacity(hasAppeared ? 1 : 0)
                                .animation(
                                    .spring(response: 0.6, dampingFraction: 0.9)
                                        .delay(0.55),
                                    value: hasAppeared
                                )
                        }
                    }
                }

                Spacer(minLength: 32)

                // MARK: - CTA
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
                    .foregroundStyle(.white)
                    .frame(height: 58)
                    .background(
                        LinearGradient(
                            colors: [DS.accent, DS.accent.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(Color.white.opacity(0.22), lineWidth: 1)
                            .shadow(
                                color: DS.accent.opacity(0.55),
                                radius: 10,
                                x: 0,
                                y: 10
                            )
                            .blendMode(.screen)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .scaleEffect(hasAppeared ? 1 : 0.9)
                    .opacity(hasAppeared ? 1 : 0)
                    .offset(y: hasAppeared ? 0 : 20)
                    .animation(
                        .spring(response: 0.7, dampingFraction: 0.85)
                            .delay(0.55),
                        value: hasAppeared
                    )
                }
                .padding(.horizontal, 24)

                Spacer(minLength: 24)
            }
        }
        .navigationBarHidden(true)
        .environment(\.colorScheme, .dark)
    }

    // MARK: - Progress Card
    private var progressCard: some View {
        VStack(spacing: 14) {

            HStack {
                Text("Course Progress")
                    .foregroundStyle(.white)
                    .font(.headline)

                Spacer()

                Text("75%")
                    .foregroundStyle(DS.accent)
                    .font(.headline.bold())
            }

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.14), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AngularGradient(
                            colors: [DS.accent, .cyan, DS.accent],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .rotationEffect(.degrees(progressPulse ? 10 : 0))
                    .scaleEffect(progressPulse ? 1.06 : 1)
                    .shadow(
                        color: DS.accent.opacity(0.9),
                        radius: progressPulse ? 18 : 9
                    )
                    .animation(
                        .interpolatingSpring(
                            mass: 0.6,
                            stiffness: 170,
                            damping: 18,
                            initialVelocity: 0.4
                        ),
                        value: progressPulse
                    )

                Image(systemName: "arrow.up.right")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .scaleEffect(progressPulse ? 1.08 : 1)
                    .animation(
                        .spring(response: 0.45, dampingFraction: 0.8),
                        value: progressPulse
                    )
            }
            .frame(width: 92, height: 92)

            Text("Keep going!")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(22)
    }
}

// MARK: - PREMIUM BORDER
struct PremiumAnimatedBorder: View {

    var cornerRadius: CGFloat

    @State private var glow: Double = 0.6
    @State private var jitter: CGFloat = 0
    @State private var gradientShift: CGFloat = 0

    var body: some View {
        ZStack {

            // Base outline
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(Color.white.opacity(0.04), lineWidth: 1)

            // Soft inner glow
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.12),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
                .blur(radius: 3)

            // Continuous animated gradient border
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color.blue.opacity(0.15),
                            Color.cyan.opacity(0.9),
                            Color.blue.opacity(0.95),
                            Color.indigo.opacity(0.8),
                            Color.blue.opacity(0.95),
                            Color.cyan.opacity(0.9),
                            Color.blue.opacity(0.15)
                        ]),
                        center: .center,
                        angle: .degrees(Double(gradientShift))
                    ),
                    lineWidth: 2
                )
                .shadow(color: Color.cyan.opacity(glow), radius: 16)
        }
        .drawingGroup()
        .offset(x: jitter, y: jitter)
        .onAppear {

            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                glow = 1.1
            }

            withAnimation(.easeInOut(duration: 0.18).repeatForever(autoreverses: true)) {
                jitter = 0.6
            }

            withAnimation(.linear(duration: 7).repeatForever(autoreverses: false)) {
                gradientShift = 360
            }
        }
    }
}

// MARK: - Floating idle effect
struct FloatingEffect: ViewModifier {
    @State private var float = false

    func body(content: Content) -> some View {
        content
            .offset(y: float ? -4 : 2)
            .scaleEffect(float ? 1.01 : 1)
            .animation(
                .easeInOut(duration: 2.2).repeatForever(autoreverses: true),
                value: float
            )
            .onAppear { float = true }
    }
}

#Preview {
    NavigationStack {
        OnboardingView2(
            goToNext: {},
            skipToEnd: {}
        )
    }
    .preferredColorScheme(.dark)
}

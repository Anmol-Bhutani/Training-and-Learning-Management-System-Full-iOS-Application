
import SwiftUI

struct ChartData: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

struct DonutChart: View {
    let data: [ChartData]
    let title: String
    let total: String
    
    @State private var animatedParams: [Double] = []
    
    init(data: [ChartData], title: String, total: String) {
        self.data = data
        self.title = title
        self.total = total
        self._animatedParams = State(initialValue: Array(repeating: 0.0, count: data.count))
    }
    
    var body: some View {
        HStack(spacing: 32) {
            // The Donut
            ZStack {
                ForEach(0..<data.count, id: \.self) { index in
                    DonutSlice(
                        startAngle: startAngle(for: index),
                        endAngle: endAngle(for: index)
                    )
                    .stroke(data[index].color, lineWidth: 20)
                    .scaleEffect(animatedParams[safe: index] ?? 0)
                    .animation(
                        Animation.spring(response: 0.5, dampingFraction: 0.6, blendDuration: 0)
                            .delay(Double(index) * 0.1),
                        value: animatedParams
                    )
                }
                
                VStack(spacing: 4) {
                    Text(title)
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text(total)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            }
            .frame(width: 160, height: 160)
            
            // The Legend
            VStack(alignment: .leading, spacing: 12) {
                ForEach(data) { item in
                    HStack {
                        Circle()
                            .fill(item.color)
                            .frame(width: 8, height: 8)
                        
                        Text(item.label)
                            .font(.system(size: 14))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        Text("\(Int(item.value))%")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.gray)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
        .onAppear {
            for i in 0..<data.count {
                animatedParams[i] = 1.0
            }
        }
    }
    
    private func startAngle(for index: Int) -> Angle {
        var sum = 0.0
        for i in 0..<index {
            sum += data[i].value
        }
        // Convert percentage 0-100 to angle
        return .degrees(sum / 100 * 360 - 90)
    }
    
    private func endAngle(for index: Int) -> Angle {
        var sum = 0.0
        for i in 0...index {
            sum += data[i].value
        }
        return .degrees(sum / 100 * 360 - 90)
    }
}

struct DonutSlice: Shape {
    var startAngle: Angle
    var endAngle: Angle
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        
        path.addArc(
            center: center,
            radius: radius,
            startAngle: startAngle,
            endAngle: endAngle,
            clockwise: false
        )
        return path
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}


// MARK: - Line Chart Components

struct LineChartData: Identifiable {
    let id = UUID()
    let label: String // X-Axis Label (e.g., Week 1)
    let value: Double // Y-Axis Value (e.g., 20)
}

struct LineChart: View {
    let data: [LineChartData]
    let title: String
    let subtitle: String
    let lineColor: Color
    
    // Normalize data for the chart
    private var normalizedData: [Double] {
        guard let max = data.map({ $0.value }).max(), max > 0 else {
            return data.map { _ in 0.0 }
        }
        return data.map { $0.value / max }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            GeometryReader { geometry in
                ZStack {
                    // Background grid lines
                    VStack {
                        Divider().background(Color.gray.opacity(0.2))
                        Spacer()
                        Divider().background(Color.gray.opacity(0.2))
                        Spacer()
                        Divider().background(Color.gray.opacity(0.2))
                    }
                    
                    // The Line
                    Path { path in
                        for (index, value) in normalizedData.enumerated() {
                            let xPosition = geometry.size.width / CGFloat(normalizedData.count - 1) * CGFloat(index)
                            let yPosition = geometry.size.height * (1 - CGFloat(value))
                            
                            if index == 0 {
                                path.move(to: CGPoint(x: xPosition, y: yPosition))
                            } else {
                                path.addLine(to: CGPoint(x: xPosition, y: yPosition))
                            }
                        }
                    }
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [lineColor, lineColor.opacity(0.5)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: lineColor.opacity(0.5), radius: 5, x: 0, y: 5)
                    
                    // Gradient Fill below the line
                    Path { path in
                        // Move to bottom left
                        path.move(to: CGPoint(x: 0, y: geometry.size.height))
                        
                        for (index, value) in normalizedData.enumerated() {
                            let xPosition = geometry.size.width / CGFloat(normalizedData.count - 1) * CGFloat(index)
                            let yPosition = geometry.size.height * (1 - CGFloat(value))
                            path.addLine(to: CGPoint(x: xPosition, y: yPosition))
                        }
                        
                        // Move to bottom right
                        path.addLine(to: CGPoint(x: geometry.size.width, y: geometry.size.height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [lineColor.opacity(0.3), lineColor.opacity(0.01)]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    // Points on the line
                    ForEach(0..<data.count, id: \.self) { index in
                        let value = normalizedData[index]
                        let xPosition = geometry.size.width / CGFloat(normalizedData.count - 1) * CGFloat(index)
                        let yPosition = geometry.size.height * (1 - CGFloat(value))
                        
                        Circle()
                            .fill(lineColor)
                            .frame(width: 8, height: 8)
                            .background(Circle().stroke(Color.black, lineWidth: 2))
                            .position(x: xPosition, y: yPosition)
                        
                        Text("\(Int(data[index].value))")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .position(x: xPosition, y: yPosition - 15)
                    }
                }
            }
            .frame(height: 150)
            
            // X-Axis Labels
            HStack {
                ForEach(data) { item in
                    Text(item.label)
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
    }
}


// MARK: - Bar Chart Components

struct BarChartData: Identifiable {
    let id = UUID()
    let category: String
    let value: Int
    let color: Color
}

struct BarChart: View {
    let data: [BarChartData]
    let title: String
    
    var maxVal: Int {
        data.map { $0.value }.max() ?? 1
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
                .foregroundColor(.white)
            
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(data) { item in
                    VStack(spacing: 8) {
                        Text("\(item.value)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        GeometryReader { geometry in
                            VStack {
                                Spacer()
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(item.color)
                                    .frame(height: max(geometry.size.height * (CGFloat(item.value) / CGFloat(maxVal)), 4))
                            }
                        }
                        .frame(height: 120)
                        
                        Text(item.category)
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding()
        .background(Color.dashboardCard)
        .cornerRadius(16)
    }
}

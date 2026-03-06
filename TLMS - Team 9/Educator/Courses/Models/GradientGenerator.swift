
import SwiftUI

struct GradientGenerator {
    // Predefined gradient palettes for course thumbnails
    private static let gradientPalettes: [[Color]] = [
        [Color(hex: "#667eea"), Color(hex: "#764ba2")], // Purple
        [Color(hex: "#f093fb"), Color(hex: "#f5576c")], // Pink-Red
        [Color(hex: "#4facfe"), Color(hex: "#00f2fe")], // Blue-Cyan
        [Color(hex: "#43e97b"), Color(hex: "#38f9d7")], // Green-Teal
        [Color(hex: "#fa709a"), Color(hex: "#fee140")], // Pink-Yellow
        [Color(hex: "#30cfd0"), Color(hex: "#330867")], // Cyan-Purple
        [Color(hex: "#a8edea"), Color(hex: "#fed6e3")], // Light Blue-Pink
        [Color(hex: "#ff9a56"), Color(hex: "#ff6a88")], // Orange-Pink
        [Color(hex: "#ffecd2"), Color(hex: "#fcb69f")], // Peach
        [Color(hex: "#6a11cb"), Color(hex: "#2575fc")]  // Deep Purple-Blue
    ]
    
    /// Generates a stable gradient for a course based on its ID
    /// - Parameter courseId: The UUID of the course
    /// - Returns: A LinearGradient that will always be the same for this course ID
    static func gradientForCourse(_ courseId: UUID) -> LinearGradient {
        // Hash the UUID to get a consistent index
        let hashValue = abs(courseId.hashValue)
        let paletteIndex = hashValue % gradientPalettes.count
        let colors = gradientPalettes[paletteIndex]
        
        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    /// Generates a stable single color for a course based on its ID
    /// - Parameter courseId: The UUID of the course
    /// - Returns: A Color that will always be the same for this course ID
    static func colorForCourse(_ courseId: UUID) -> Color {
        let hashValue = abs(courseId.hashValue)
        let paletteIndex = hashValue % gradientPalettes.count
        return gradientPalettes[paletteIndex][0]
    }
}

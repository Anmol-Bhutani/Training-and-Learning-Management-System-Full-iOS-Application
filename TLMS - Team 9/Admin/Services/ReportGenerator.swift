import Foundation
import PDFKit
import SwiftUI

class ReportGenerator {
    static let shared = ReportGenerator()
    
    private init() {}
    
    // MARK: - CSV Generation
    func generateCSV(stats: [AnalyticsStat], performance: [CoursePerformance], trends: [EnrollmentTrend], regions: [RegionalCount]) -> URL? {
        var csvString = "Admin Analytics Report\n"
        csvString += "Generated on \(Date().formatted())\n\n"
        
        // Stats
        csvString += "--- Global Stats ---\n"
        csvString += "Metric,Value,Growth\n"
        for stat in stats {
            csvString += "\(stat.title),\(stat.value),\(stat.formattedGrowth)\n"
        }
        csvString += "\n"
        
        // Course Performance
        csvString += "--- Course Performance ---\n"
        csvString += "Course Name,Completion Rate,Avg Score\n"
        for course in performance {
            csvString += "\(course.name),\(Int(course.completionRate * 100))%,\(course.avgScore)%\n"
        }
        csvString += "\n"
        
        // Enrollment Trends
        csvString += "--- Enrollment Trends (Last 6 Months) ---\n"
        csvString += "Month,Enrollments\n"
        for trend in trends {
            csvString += "\(trend.month),\(Int(trend.value))\n"
        }
        csvString += "\n"
        
        // Regional Distribution
        csvString += "--- Regional Distribution ---\n"
        csvString += "Region,User Count\n"
        for region in regions {
            csvString += "\(region.region),\(region.count)\n"
        }
        
        // Save to temp file
        let fileName = "Analytics_Report_\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).csv"
        return saveToBeforeShare(data: csvString.data(using: .utf8), fileName: fileName)
    }
    
    // MARK: - PDF Generation
    func generatePDF(stats: [AnalyticsStat], performance: [CoursePerformance], trends: [EnrollmentTrend], regions: [RegionalCount]) -> URL? {
        let pdfMetaData = [
            kCGPDFContextCreator: "TLMS Admin",
            kCGPDFContextAuthor: "Admin User",
            kCGPDFContextTitle: "Analytics Report"
        ]
        
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageWidth = 8.5 * 72.0
        let pageHeight = 11 * 72.0
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { (context) in
            context.beginPage()
            
            let titleAttributes = [NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 24)]
            let headerAttributes = [NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 18)]
            let textAttributes = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12)]
            
            var yPosition: CGFloat = 50
            let margin: CGFloat = 50
            
            // Title
            let title = "Admin Analytics Report"
            title.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: titleAttributes)
            yPosition += 40
            
            let date = "Generated on \(Date().formatted())"
            date.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: textAttributes)
            yPosition += 40
            
            // Stats
            "Global Stats".draw(at: CGPoint(x: margin, y: yPosition), withAttributes: headerAttributes)
            yPosition += 30
            
            for stat in stats {
                let line = "\(stat.title): \(stat.value) (Growth: \(stat.formattedGrowth))"
                line.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: textAttributes)
                yPosition += 20
            }
            yPosition += 30
            
            // Course Performance
            "Top Course Performance".draw(at: CGPoint(x: margin, y: yPosition), withAttributes: headerAttributes)
            yPosition += 30
            
            for course in performance {
                let line = "\(course.name) - Completion: \(Int(course.completionRate * 100))%, Avg Score: \(course.avgScore)%"
                line.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: textAttributes)
                yPosition += 20
            }
            yPosition += 30
            
            // Enrollment Trends
            "Enrollment Trends".draw(at: CGPoint(x: margin, y: yPosition), withAttributes: headerAttributes)
            yPosition += 30
            
            for trend in trends {
                let line = "\(trend.month): \(Int(trend.value)) Enrollments"
                line.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: textAttributes)
                yPosition += 20
            }
            yPosition += 30
            
            // Regional Distribution
            "Regional Distribution".draw(at: CGPoint(x: margin, y: yPosition), withAttributes: headerAttributes)
            yPosition += 30
            
            for region in regions {
                let line = "\(region.region): \(region.count) Users"
                line.draw(at: CGPoint(x: margin, y: yPosition), withAttributes: textAttributes)
                yPosition += 20
            }
        }
        
        let fileName = "Analytics_Report_\(Date().formatted(date: .numeric, time: .omitted).replacingOccurrences(of: "/", with: "-")).pdf"
        return saveToBeforeShare(data: data, fileName: fileName)
    }
    
    private func saveToBeforeShare(data: Data?, fileName: String) -> URL? {
        guard let data = data else { return nil }
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent(fileName)
        
        do {
            try data.write(to: fileURL)
            return fileURL
        } catch {
            print("❌ ReportGenerator: Failed to save file: \(error)")
            return nil
        }
    }
}

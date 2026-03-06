import SwiftUI
import Combine

enum ExportFormat: String, CaseIterable {
    case pdf = "PDF"
    case csv = "CSV"
    
    var title: String {
        return "Export as \(self.rawValue)"
    }
    
    var subtitle: String {
        switch self {
        case .pdf: return "Portable Document Format"
        case .csv: return "Comma Separated Values"
        }
    }
    
    var iconName: String {
        switch self {
        case .pdf: return "doc.text.fill"
        case .csv: return "tablecells.fill"
        }
    }
}

final class ExportReportViewModel: ObservableObject {
    @Published var selectedFormat: ExportFormat = .pdf
}

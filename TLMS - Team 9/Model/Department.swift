import Foundation

enum Department: String, CaseIterable, Identifiable, Codable {
    case computerScience = "Computer Science"
    case informationTechnology = "Information Technology"
    case electronics = "Electronics Engineering"
    case mechanical = "Mechanical Engineering"
    case civil = "Civil Engineering"
    case electrical = "Electrical Engineering"
    case business = "Business Administration"
    case management = "Management"
    case mathematics = "Mathematics"
    case physics = "Physics"
    case chemistry = "Chemistry"
    case other = "Other"
    
    var id: String { rawValue }
    
    static var allValues: [String] {
        allCases.map { $0.rawValue }
    }
}

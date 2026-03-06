

import Foundation

struct Member: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let avatarSystemName: String
    let avatarColor: String
    // Add real DB properties later if needed
}

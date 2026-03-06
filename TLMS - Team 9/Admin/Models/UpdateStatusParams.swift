import Foundation

// Independent struct for RPC params
struct UpdateStatusParams: Encodable, Sendable {
    let user_id: UUID
    let status: Bool
}

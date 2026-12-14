import Foundation

/// Represents a text note or clipboard snippet stored in the notch shelf.
struct TextNote: Identifiable, Codable, Equatable {
    let id: UUID
    var text: String
    let dateAdded: Date

    init(id: UUID = UUID(), text: String, dateAdded: Date = Date()) {
        self.id = id
        self.text = text
        self.dateAdded = dateAdded
    }
}

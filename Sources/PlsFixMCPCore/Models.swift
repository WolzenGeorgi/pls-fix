import Foundation

public struct MCPToolDefinition: Sendable {
    public let name: String
    public let description: String
    public nonisolated(unsafe) let inputSchema: [String: Any]

    public init(name: String, description: String, inputSchema: [String: Any]) {
        self.name = name
        self.description = description
        self.inputSchema = inputSchema
    }

    public func toDictionary() -> [String: Any] {
        [
            "name": name,
            "description": description,
            "inputSchema": inputSchema
        ]
    }
}

public enum MCPContentItem: Sendable {
    case text(String)
    case image(data: String, mimeType: String)

    public func toDictionary() -> [String: Any] {
        switch self {
        case .text(let text):
            return ["type": "text", "text": text]
        case .image(let data, let mimeType):
            return ["type": "image", "data": data, "mimeType": mimeType]
        }
    }
}

public enum MCPError: Error, Sendable {
    case fileNotFound(String)
    case invalidArguments(String)
    case readError(String)
}

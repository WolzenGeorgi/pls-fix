import Foundation

public struct JSONRPCHandler: Sendable {

    public init() {}

    public func handle(data: Data) -> [String: Any]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return errorResponse(id: nil, code: -32700, message: "Parse error")
        }

        guard let method = json["method"] as? String else {
            return errorResponse(id: json["id"], code: -32600, message: "Invalid request: missing method")
        }

        let id = json["id"]

        // Notifications (no id) don't need a response
        if id == nil {
            return nil
        }

        switch method {
        case "initialize":
            return initializeResponse(id: id)
        case "tools/list":
            return toolsListResponse(id: id)
        case "tools/call":
            return toolsCallResponse(id: id, params: json["params"] as? [String: Any])
        default:
            return errorResponse(id: id, code: -32601, message: "Method not found: \(method)")
        }
    }

    // MARK: - Responses

    private func initializeResponse(id: Any?) -> [String: Any] {
        [
            "jsonrpc": "2.0",
            "id": id as Any,
            "result": [
                "protocolVersion": "2024-11-05",
                "capabilities": ["tools": [:] as [String: Any]] as [String: Any],
                "serverInfo": [
                    "name": "plsfix-mcp",
                    "version": "1.0.0"
                ] as [String: Any]
            ] as [String: Any]
        ]
    }

    private func toolsListResponse(id: Any?) -> [String: Any] {
        let tools: [[String: Any]] = MCPTools.allTools.map { $0.toDictionary() }
        return [
            "jsonrpc": "2.0",
            "id": id as Any,
            "result": [
                "tools": tools
            ] as [String: Any]
        ]
    }

    private func toolsCallResponse(id: Any?, params: [String: Any]?) -> [String: Any] {
        guard let params = params,
              let toolName = params["name"] as? String else {
            return errorResponse(id: id, code: -32602, message: "Invalid params: missing tool name")
        }

        let arguments: [String: Any] = params["arguments"] as? [String: Any] ?? [:]
        let contentItems: [MCPContentItem] = MCPTools.execute(toolName: toolName, arguments: arguments)
        let content: [[String: Any]] = contentItems.map { $0.toDictionary() }

        return [
            "jsonrpc": "2.0",
            "id": id as Any,
            "result": [
                "content": content
            ] as [String: Any]
        ]
    }

    // MARK: - Error

    private func errorResponse(id: Any?, code: Int, message: String) -> [String: Any] {
        var response: [String: Any] = [
            "jsonrpc": "2.0",
            "error": [
                "code": code,
                "message": message
            ] as [String: Any]
        ]
        if let id = id {
            response["id"] = id
        }
        return response
    }
}

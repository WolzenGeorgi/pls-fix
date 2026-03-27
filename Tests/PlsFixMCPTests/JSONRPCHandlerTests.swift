import Testing
@testable import PlsFixMCPCore

@Suite("JSONRPCHandler Tests")
struct JSONRPCHandlerTests {

    let handler = JSONRPCHandler()

    // MARK: - Helpers

    private func responseResult(_ response: [String: Any]?) -> [String: Any]? {
        response?["result"] as? [String: Any]
    }

    private func responseError(_ response: [String: Any]?) -> [String: Any]? {
        response?["error"] as? [String: Any]
    }

    // MARK: - initialize

    @Test("initialize returns protocolVersion and serverInfo")
    func initializeResponse() {
        let data = TestHelpers.jsonData(from: ["jsonrpc": "2.0", "id": 1, "method": "initialize"])
        let response = handler.handle(data: data)

        #expect(response != nil)
        #expect(response?["jsonrpc"] as? String == "2.0")
        #expect(response?["id"] as? Int == 1)

        let result = responseResult(response)
        #expect(result != nil)
        #expect(result?["protocolVersion"] as? String == "2024-11-05")

        let serverInfo = result?["serverInfo"] as? [String: Any]
        #expect(serverInfo?["name"] as? String == "plsfix-mcp")
        #expect(serverInfo?["version"] as? String == "1.0.0")
    }

    // MARK: - tools/list

    @Test("tools/list returns list of tools")
    func toolsListResponse() {
        let data = TestHelpers.jsonData(from: ["jsonrpc": "2.0", "id": 2, "method": "tools/list"])
        let response = handler.handle(data: data)

        #expect(response != nil)
        let result = responseResult(response)
        let tools = result?["tools"] as? [[String: Any]]
        #expect(tools != nil)
        #expect(tools?.count == 4)

        let toolNames = tools?.compactMap { $0["name"] as? String }
        #expect(toolNames?.contains("read_annotations") == true)
        #expect(toolNames?.contains("read_annotations_markdown") == true)
        #expect(toolNames?.contains("read_screenshot") == true)
        #expect(toolNames?.contains("list_screenshots") == true)
    }

    // MARK: - tools/call

    @Test("tools/call with valid tool returns result with content")
    func toolsCallValidTool() {
        let data = TestHelpers.jsonData(from: [
            "jsonrpc": "2.0",
            "id": 3,
            "method": "tools/call",
            "params": [
                "name": "read_annotations",
                "arguments": ["project_path": "/nonexistent/path"]
            ] as [String: Any]
        ])
        let response = handler.handle(data: data)

        #expect(response != nil)
        #expect(response?["jsonrpc"] as? String == "2.0")

        let result = responseResult(response)
        let content = result?["content"] as? [[String: Any]]
        #expect(content != nil)
        #expect(content?.isEmpty == false)
    }

    @Test("tools/call with missing tool name returns error -32602")
    func toolsCallMissingToolName() {
        let data = TestHelpers.jsonData(from: [
            "jsonrpc": "2.0",
            "id": 4,
            "method": "tools/call",
            "params": [:] as [String: Any]
        ])
        let response = handler.handle(data: data)

        #expect(response != nil)
        let error = responseError(response)
        #expect(error?["code"] as? Int == -32602)
        #expect(error?["message"] as? String == "Invalid params: missing tool name")
    }

    // MARK: - Unknown method

    @Test("Unknown method returns error -32601")
    func unknownMethod() {
        let data = TestHelpers.jsonData(from: ["jsonrpc": "2.0", "id": 5, "method": "nonexistent/method"])
        let response = handler.handle(data: data)

        #expect(response != nil)
        let error = responseError(response)
        #expect(error?["code"] as? Int == -32601)
        let message = error?["message"] as? String
        #expect(message?.contains("Method not found") == true)
    }

    // MARK: - Invalid JSON

    @Test("Invalid JSON returns parse error -32700")
    func invalidJSON() {
        let data = TestHelpers.invalidJSONData()
        let response = handler.handle(data: data)

        #expect(response != nil)
        let error = responseError(response)
        #expect(error?["code"] as? Int == -32700)
        #expect(error?["message"] as? String == "Parse error")
    }

    // MARK: - Missing method field

    @Test("Missing method field returns error -32600")
    func missingMethodField() {
        let data = TestHelpers.jsonData(from: ["jsonrpc": "2.0", "id": 6])
        let response = handler.handle(data: data)

        #expect(response != nil)
        let error = responseError(response)
        #expect(error?["code"] as? Int == -32600)
        let message = error?["message"] as? String
        #expect(message?.contains("missing method") == true)
    }

    // MARK: - Notification (no id)

    @Test("Notification without id returns nil")
    func notificationReturnsNil() {
        let data = TestHelpers.jsonData(from: ["jsonrpc": "2.0", "method": "initialize"])
        let response = handler.handle(data: data)

        #expect(response == nil)
    }

    // MARK: - jsonrpc field

    @Test("Response always includes jsonrpc 2.0")
    func responseIncludesJsonrpcVersion() {
        let requests: [[String: Any]] = [
            ["jsonrpc": "2.0", "id": 10, "method": "initialize"],
            ["jsonrpc": "2.0", "id": 11, "method": "tools/list"],
            ["jsonrpc": "2.0", "id": 12, "method": "unknown_method"],
        ]

        for request in requests {
            let data = TestHelpers.jsonData(from: request)
            let response = handler.handle(data: data)
            #expect(response?["jsonrpc"] as? String == "2.0")
        }

        let invalidData = TestHelpers.invalidJSONData()
        let errorResponse = handler.handle(data: invalidData)
        #expect(errorResponse?["jsonrpc"] as? String == "2.0")
    }
}

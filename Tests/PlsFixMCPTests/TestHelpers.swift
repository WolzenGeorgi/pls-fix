import Foundation

enum TestHelpers {
    static func jsonData(from dict: [String: Any]) -> Data {
        try! JSONSerialization.data(withJSONObject: dict)
    }

    static func invalidJSONData() -> Data {
        "not valid json{{{".data(using: .utf8)!
    }

    static func makeTempDir() -> String {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("plsfix-test-\(UUID().uuidString)")
            .path
        try! FileManager.default.createDirectory(atPath: tempDir, withIntermediateDirectories: true)
        return tempDir
    }

    static func cleanup(_ path: String) {
        try? FileManager.default.removeItem(atPath: path)
    }

    static func createDirectory(at path: String) {
        try! FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
    }

    static func writeFile(at path: String, content: String) {
        try! content.write(toFile: path, atomically: true, encoding: .utf8)
    }

    static func createFile(at path: String, data: Data) {
        FileManager.default.createFile(atPath: path, contents: data)
    }

    static func appendPathComponent(_ base: String, _ component: String) -> String {
        (base as NSString).appendingPathComponent(component)
    }

    static func uniqueNonexistentPath() -> String {
        "/nonexistent/path/\(UUID().uuidString)"
    }

    static func fakePNGData() -> Data {
        Data([0x89, 0x50, 0x4E, 0x47])
    }
}

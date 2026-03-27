import Foundation

public struct MCPTools: Sendable {

    public static let allTools: [MCPToolDefinition] = [
        MCPToolDefinition(
            name: "read_annotations",
            description: "Read UI annotations from .plsfix/tasks.json",
            inputSchema: [
                "type": "object",
                "properties": [
                    "project_path": [
                        "type": "string",
                        "description": "Path to the project directory"
                    ] as [String: Any]
                ] as [String: Any],
                "required": ["project_path"]
            ] as [String: Any]
        ),
        MCPToolDefinition(
            name: "read_annotations_markdown",
            description: "Read UI annotations from .plsfix/tasks.md as formatted markdown",
            inputSchema: [
                "type": "object",
                "properties": [
                    "project_path": [
                        "type": "string",
                        "description": "Path to the project directory"
                    ] as [String: Any]
                ] as [String: Any],
                "required": ["project_path"]
            ] as [String: Any]
        ),
        MCPToolDefinition(
            name: "read_screenshot",
            description: "Returns the latest screenshot as base64-encoded PNG",
            inputSchema: [
                "type": "object",
                "properties": [
                    "project_path": [
                        "type": "string",
                        "description": "Path to the project directory"
                    ] as [String: Any],
                    "annotated": [
                        "type": "boolean",
                        "description": "If true, return the annotated screenshot instead of the clean one"
                    ] as [String: Any]
                ] as [String: Any],
                "required": ["project_path"]
            ] as [String: Any]
        ),
        MCPToolDefinition(
            name: "list_screenshots",
            description: "Lists available screenshots with filenames and dates",
            inputSchema: [
                "type": "object",
                "properties": [
                    "project_path": [
                        "type": "string",
                        "description": "Path to the project directory"
                    ] as [String: Any]
                ] as [String: Any],
                "required": ["project_path"]
            ] as [String: Any]
        )
    ]

    public static func execute(toolName: String, arguments: [String: Any]) -> [MCPContentItem] {
        switch toolName {
        case "read_annotations":
            return readAnnotations(arguments: arguments)
        case "read_annotations_markdown":
            return readAnnotationsMarkdown(arguments: arguments)
        case "read_screenshot":
            return readScreenshot(arguments: arguments)
        case "list_screenshots":
            return listScreenshots(arguments: arguments)
        default:
            return [.text("Unknown tool: \(toolName)")]
        }
    }

    // MARK: - Helpers

    private static let maxScreenshotSize: Int = 50_000_000

    private static func sanitizedProjectPath(_ arguments: [String: Any]) -> String? {
        guard let projectPath = arguments["project_path"] as? String else { return nil }
        let resolved: String = URL(fileURLWithPath: projectPath).standardizedFileURL.path
        guard !resolved.contains("..") else { return nil }
        return resolved
    }

    private static func readTextFile(arguments: [String: Any], subpath: String) -> [MCPContentItem] {
        guard let projectPath = sanitizedProjectPath(arguments) else {
            return [.text("Error: missing or invalid 'project_path'")]
        }

        let filePath: String = (projectPath as NSString).appendingPathComponent(subpath)
        do {
            let content: String = try String(contentsOfFile: filePath, encoding: .utf8)
            return [.text(content)]
        } catch {
            return [.text("No annotations found at \(filePath). Run pls fix to create annotations.")]
        }
    }

    // MARK: - Tool Implementations

    private static func readAnnotations(arguments: [String: Any]) -> [MCPContentItem] {
        readTextFile(arguments: arguments, subpath: ".plsfix/tasks.json")
    }

    private static func readAnnotationsMarkdown(arguments: [String: Any]) -> [MCPContentItem] {
        readTextFile(arguments: arguments, subpath: ".plsfix/tasks.md")
    }

    private static func readScreenshot(arguments: [String: Any]) -> [MCPContentItem] {
        guard let projectPath = sanitizedProjectPath(arguments) else {
            return [.text("Error: missing or invalid 'project_path'")]
        }

        let annotated: Bool = arguments["annotated"] as? Bool ?? false
        let screenshotsDir: String = (projectPath as NSString).appendingPathComponent(".plsfix/screenshots")

        do {
            let files: [String] = try FileManager.default.contentsOfDirectory(atPath: screenshotsDir)
            let prefix: String = annotated ? "annotated-" : "screenshot-"
            let pngFiles: [String] = files.filter { $0.hasPrefix(prefix) && $0.hasSuffix(".png") }

            guard let latestFile = pngFiles.sorted().last else {
                let kind: String = annotated ? "annotated" : "clean"
                return [.text("No \(kind) screenshots found in \(screenshotsDir).")]
            }

            let filePath: String = (screenshotsDir as NSString).appendingPathComponent(latestFile)
            let fileSize = (try? FileManager.default.attributesOfItem(atPath: filePath)[.size] as? Int) ?? 0
            guard fileSize <= maxScreenshotSize else {
                return [.text("Error: screenshot too large (\(fileSize / 1_000_000)MB, max 50MB)")]
            }
            let data: Data = try Data(contentsOf: URL(fileURLWithPath: filePath))
            let base64: String = data.base64EncodedString()

            return [.image(data: base64, mimeType: "image/png")]
        } catch {
            return [.text("No screenshots directory found at \(screenshotsDir).")]
        }
    }

    private static let listDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .medium
        return f
    }()

    private static func listScreenshots(arguments: [String: Any]) -> [MCPContentItem] {
        guard let projectPath = sanitizedProjectPath(arguments) else {
            return [.text("Error: missing or invalid 'project_path'")]
        }

        let screenshotsDir: String = (projectPath as NSString).appendingPathComponent(".plsfix/screenshots")

        do {
            let files: [String] = try FileManager.default.contentsOfDirectory(atPath: screenshotsDir)
            let pngFiles: [String] = files.filter { $0.hasSuffix(".png") }.sorted()

            guard !pngFiles.isEmpty else {
                return [.text("No screenshots found in \(screenshotsDir).")]
            }

            var lines: [String] = ["Screenshots in \(screenshotsDir):", ""]
            for file in pngFiles {
                let filePath: String = (screenshotsDir as NSString).appendingPathComponent(file)
                let attributes = try? FileManager.default.attributesOfItem(atPath: filePath)
                let modDate: Date = attributes?[.modificationDate] as? Date ?? Date.distantPast

                let isAnnotated: Bool = file.hasPrefix("annotated-")
                let label: String = isAnnotated ? "[annotated]" : "[clean]"

                lines.append("- \(file) \(label) — \(listDateFormatter.string(from: modDate))")
            }

            return [.text(lines.joined(separator: "\n"))]
        } catch {
            return [.text("No screenshots directory found at \(screenshotsDir).")]
        }
    }
}

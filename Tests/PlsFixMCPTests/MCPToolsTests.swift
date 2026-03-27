import Testing
@testable import PlsFixMCPCore

@Suite("MCPTools Tests")
struct MCPToolsTests {

    // MARK: - Helpers

    private func textContent(_ items: [MCPContentItem]) -> String? {
        for item in items {
            if case .text(let text) = item {
                return text
            }
        }
        return nil
    }

    // MARK: - allTools

    @Test("allTools has 4 tools")
    func allToolsCount() {
        #expect(MCPTools.allTools.count == 4)
    }

    @Test("allTools contains expected tool names")
    func allToolsNames() {
        let names = MCPTools.allTools.map(\.name)
        #expect(names.contains("read_annotations"))
        #expect(names.contains("read_annotations_markdown"))
        #expect(names.contains("read_screenshot"))
        #expect(names.contains("list_screenshots"))
    }

    // MARK: - Unknown tool

    @Test("execute with unknown tool returns 'Unknown tool:' text")
    func unknownTool() {
        let result = MCPTools.execute(toolName: "nonexistent", arguments: [:])
        let text = textContent(result)
        #expect(text?.contains("Unknown tool:") == true)
        #expect(text?.contains("nonexistent") == true)
    }

    // MARK: - read_annotations

    @Test("read_annotations with missing project_path returns error text")
    func readAnnotationsMissingPath() {
        let result = MCPTools.execute(toolName: "read_annotations", arguments: [:])
        let text = textContent(result)
        #expect(text?.contains("missing or invalid 'project_path'") == true)
    }

    @Test("read_annotations with nonexistent path returns 'No annotations found'")
    func readAnnotationsNonexistentPath() {
        let result = MCPTools.execute(
            toolName: "read_annotations",
            arguments: ["project_path": TestHelpers.uniqueNonexistentPath()]
        )
        let text = textContent(result)
        #expect(text?.contains("No annotations found") == true)
    }

    @Test("read_annotations with valid file returns file contents")
    func readAnnotationsValidFile() {
        let tempDir = TestHelpers.makeTempDir()
        defer { TestHelpers.cleanup(tempDir) }

        let plsfixDir = TestHelpers.appendPathComponent(tempDir, ".plsfix")
        TestHelpers.createDirectory(at: plsfixDir)

        let tasksPath = TestHelpers.appendPathComponent(plsfixDir, "tasks.json")
        let testContent = "{\"annotations\": [{\"text\": \"Fix this button\"}]}"
        TestHelpers.writeFile(at: tasksPath, content: testContent)

        let result = MCPTools.execute(
            toolName: "read_annotations",
            arguments: ["project_path": tempDir]
        )
        let text = textContent(result)
        #expect(text == testContent)
    }

    // MARK: - read_annotations_markdown

    @Test("read_annotations_markdown with missing project_path returns error text")
    func readAnnotationsMarkdownMissingPath() {
        let result = MCPTools.execute(toolName: "read_annotations_markdown", arguments: [:])
        let text = textContent(result)
        #expect(text?.contains("missing or invalid 'project_path'") == true)
    }

    @Test("read_annotations_markdown with nonexistent path returns 'No annotations found'")
    func readAnnotationsMarkdownNonexistentPath() {
        let result = MCPTools.execute(
            toolName: "read_annotations_markdown",
            arguments: ["project_path": TestHelpers.uniqueNonexistentPath()]
        )
        let text = textContent(result)
        #expect(text?.contains("No annotations found") == true)
    }

    @Test("read_annotations_markdown with valid file returns file contents")
    func readAnnotationsMarkdownValidFile() {
        let tempDir = TestHelpers.makeTempDir()
        defer { TestHelpers.cleanup(tempDir) }

        let plsfixDir = TestHelpers.appendPathComponent(tempDir, ".plsfix")
        TestHelpers.createDirectory(at: plsfixDir)

        let tasksPath = TestHelpers.appendPathComponent(plsfixDir, "tasks.md")
        let testContent = "# Annotations\n\n- Fix the header alignment"
        TestHelpers.writeFile(at: tasksPath, content: testContent)

        let result = MCPTools.execute(
            toolName: "read_annotations_markdown",
            arguments: ["project_path": tempDir]
        )
        let text = textContent(result)
        #expect(text == testContent)
    }

    // MARK: - list_screenshots

    @Test("list_screenshots with missing project_path returns error text")
    func listScreenshotsMissingPath() {
        let result = MCPTools.execute(toolName: "list_screenshots", arguments: [:])
        let text = textContent(result)
        #expect(text?.contains("missing or invalid 'project_path'") == true)
    }

    @Test("list_screenshots with nonexistent path returns 'No screenshots directory found'")
    func listScreenshotsNonexistentPath() {
        let result = MCPTools.execute(
            toolName: "list_screenshots",
            arguments: ["project_path": TestHelpers.uniqueNonexistentPath()]
        )
        let text = textContent(result)
        #expect(text?.contains("No screenshots directory found") == true)
    }

    @Test("list_screenshots with empty directory returns 'No screenshots found'")
    func listScreenshotsEmptyDir() {
        let tempDir = TestHelpers.makeTempDir()
        defer { TestHelpers.cleanup(tempDir) }

        let screenshotsDir = TestHelpers.appendPathComponent(tempDir, ".plsfix/screenshots")
        TestHelpers.createDirectory(at: screenshotsDir)

        let result = MCPTools.execute(
            toolName: "list_screenshots",
            arguments: ["project_path": tempDir]
        )
        let text = textContent(result)
        #expect(text?.contains("No screenshots found") == true)
    }

    @Test("list_screenshots with PNG files returns listing")
    func listScreenshotsWithPNGs() {
        let tempDir = TestHelpers.makeTempDir()
        defer { TestHelpers.cleanup(tempDir) }

        let screenshotsDir = TestHelpers.appendPathComponent(tempDir, ".plsfix/screenshots")
        TestHelpers.createDirectory(at: screenshotsDir)

        let pngData = TestHelpers.fakePNGData()
        let file1 = TestHelpers.appendPathComponent(screenshotsDir, "screenshot-2024-01-01.png")
        let file2 = TestHelpers.appendPathComponent(screenshotsDir, "annotated-2024-01-01.png")
        TestHelpers.createFile(at: file1, data: pngData)
        TestHelpers.createFile(at: file2, data: pngData)

        let result = MCPTools.execute(
            toolName: "list_screenshots",
            arguments: ["project_path": tempDir]
        )
        let text = textContent(result)
        #expect(text?.contains("screenshot-2024-01-01.png") == true)
        #expect(text?.contains("annotated-2024-01-01.png") == true)
        #expect(text?.contains("[clean]") == true)
        #expect(text?.contains("[annotated]") == true)
    }
}

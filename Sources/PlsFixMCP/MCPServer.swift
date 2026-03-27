import Foundation
import PlsFixMCPCore

@main
struct PlsFixMCPServer {
    static func main() {
        let handler: JSONRPCHandler = JSONRPCHandler()

        while let line = readLine() {
            guard let data = line.data(using: .utf8) else { continue }

            if let response = handler.handle(data: data) {
                guard let responseData = try? JSONSerialization.data(withJSONObject: response),
                      let responseString = String(data: responseData, encoding: .utf8) else {
                    continue
                }
                print(responseString)
                fflush(stdout)
            }
        }
    }
}

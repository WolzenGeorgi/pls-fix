/// This file imports Foundation separately from Testing to work around the
/// missing _Testing_Foundation.swiftmodule in Swift 6.2 CommandLineTools.
/// Test files should NOT import Foundation directly alongside Testing.
@_exported import Foundation

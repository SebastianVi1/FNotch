import Foundation

/// The one way to run the adapter: perl, with no input and no error output. The caller
/// chooses where standard output goes.
enum AdapterProcess {
    static func perl(arguments: [String], qualityOfService: QualityOfService) -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        process.arguments = arguments
        process.qualityOfService = qualityOfService
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        return process
    }
}

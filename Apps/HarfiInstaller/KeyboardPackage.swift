import Foundation
import CryptoKit

enum InstallError: LocalizedError {
    case damaged, conflict, failed
    var errorDescription: String? {
        switch self {
        case .damaged: return "The keyboard did not pass verification. Download Harfi.dmg again."
        case .conflict: return "A different app or a newer version of Harfi is already in your Input Methods folder."
        case .failed: return "Check that you have 1 GB of free space and can write to your Library folder."
        }
    }
}

struct KeyboardPackage {
    static let identifier = "lb.aub.arabizi.inputmethod.ArabiziIME"
    let archive: URL
    let digest: String
    let folder: URL
    var destination: URL { folder.appendingPathComponent("ArabiziIME.app") }

    private func run(_ tool: String, _ arguments: [String], failure: InstallError) throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: tool)
        task.arguments = arguments
        try task.run()
        task.waitUntilExit()
        guard task.terminationStatus == 0 else { throw failure }
    }

    private func verifyArchive() throws {
        let input = try FileHandle(forReadingFrom: archive)
        defer { try? input.close() }
        var hash = SHA256()
        while let block = try input.read(upToCount: 1024 * 1024), !block.isEmpty {
            hash.update(data: block)
        }
        let actual = hash.finalize().map { String(format: "%02x", $0) }.joined()
        guard actual == digest else { throw InstallError.damaged }
    }

    private func version(_ url: URL) throws -> Int {
        let file = url.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: file),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              info["CFBundleIdentifier"] as? String == Self.identifier,
              let build = info["CFBundleVersion"] as? String, let number = Int(build)
        else { throw InstallError.conflict }
        return number
    }

    // Stage on the destination volume. An update exchanges the directories in one operation.
    func install() throws {
        let fm = FileManager.default
        try verifyArchive()
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let staging = folder.appendingPathComponent(".harfi-\(UUID().uuidString)")
        try fm.createDirectory(at: staging, withIntermediateDirectories: false,
                               attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: staging) }
        let app = staging.appendingPathComponent(destination.lastPathComponent)
        try run("/usr/bin/ditto", ["-x", "-k", archive.path, staging.path], failure: .failed)
        let incoming = try version(app)
        try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path], failure: .damaged)
        if fm.fileExists(atPath: destination.path) {
            guard try destination.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true,
                  try version(destination) <= incoming else { throw InstallError.conflict }
            guard renamex_np(app.path, destination.path, UInt32(RENAME_SWAP)) == 0 else {
                throw InstallError.failed
            }
        } else {
            try fm.moveItem(at: app, to: destination)
        }
    }
}

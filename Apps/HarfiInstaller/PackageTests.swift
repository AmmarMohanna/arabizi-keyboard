import Foundation

// Run with scripts/test_dmg.sh. Never register the test keyboard or change the active keyboard.
@main
struct PackageTests {
    static func main() throws {
        let volume = URL(fileURLWithPath: CommandLine.arguments[1])
        let folder = URL(fileURLWithPath: CommandLine.arguments[2]).appendingPathComponent("Input Methods")
        let installer = volume.appendingPathComponent("Install Harfi.app/Contents")
        let info = try Data(contentsOf: installer.appendingPathComponent("Info.plist"))
        let plist = try PropertyListSerialization.propertyList(from: info, format: nil) as! [String: Any]
        let payload = installer.appendingPathComponent("Resources/Keyboard.zip")
        let package = KeyboardPackage(archive: payload, digest: plist["KeyboardSHA256"] as! String, folder: folder)
        let fm = FileManager.default
        try package.install()
        let marker = package.destination.appendingPathComponent("old-file")
        let words = folder.appendingPathComponent("test-words")
        try Data("saved".utf8).write(to: words)
        try Data().write(to: marker)
        let bad = KeyboardPackage(archive: words, digest: package.digest, folder: folder)
        do {
            try bad.install()
            fatalError("accepted corrupt package")
        } catch InstallError.damaged {}
        precondition(fm.fileExists(atPath: marker.path))
        try package.install()
        precondition(!fm.fileExists(atPath: marker.path))
        let saved = try Data(contentsOf: words)
        precondition(saved == Data("saved".utf8))
        let file = package.destination.appendingPathComponent("Contents/Info.plist")
        var newer = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: Any]
        let original = try Data(contentsOf: file)
        newer["CFBundleVersion"] = "999999"
        try PropertyListSerialization.data(fromPropertyList: newer, format: .xml, options: 0).write(to: file)
        do {
            try package.install()
            fatalError("allowed downgrade")
        } catch InstallError.conflict {}
        try original.write(to: file)
        print("Fresh install, damaged package, replacement, neighboring files and downgrade checks passed.")
    }
}

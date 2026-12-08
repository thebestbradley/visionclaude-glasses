import Foundation

/// Every print() in the app also goes to Documents/visionclaude.log (last ~2 MB),
/// so a session can be checked afterwards, e.g. after testing with the phone locked.
enum FileLog {
    static let url: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("visionclaude.log")
    private static let queue = DispatchQueue(label: "visionclaude.filelog")
    private static let stamp: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"; return f
    }()

    static func write(_ line: String) {
        let text = "\(stamp.string(from: Date())) \(line)\n"
        queue.async {
            guard let data = text.data(using: .utf8) else { return }
            if let h = try? FileHandle(forWritingTo: url) {
                if let size = try? h.seekToEnd(), size > 2_000_000 {
                    try? h.close()
                    try? FileManager.default.removeItem(at: url.deletingLastPathComponent().appendingPathComponent("visionclaude.old.log"))
                    try? FileManager.default.moveItem(at: url, to: url.deletingLastPathComponent().appendingPathComponent("visionclaude.old.log"))
                    try? data.write(to: url)
                    return
                }
                try? h.write(contentsOf: data)
                try? h.close()
            } else {
                try? data.write(to: url)
            }
        }
    }
}

/// Shadows Swift.print for this module: console + log file.
func print(_ items: Any..., separator: String = " ", terminator: String = "\n") {
    let line = items.map { "\($0)" }.joined(separator: separator)
    Swift.print(line, terminator: terminator)
    FileLog.write(line)
}

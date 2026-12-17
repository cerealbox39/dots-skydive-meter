import Foundation
import Quota

final class Feed {
    private let rpc = DispatchQueue(label: "meter.rpc", qos: .utility)
    private let logs = DispatchQueue(label: "meter.logs", qos: .utility)
    private var offsets = [URL:UInt64]()
    private var partial = [URL:Data]()
    private var busy = false
    private var latest = Date.distantPast
    var receive: (Reading?,String) -> Void = { _,_ in }

    func poll() {
        guard !busy else { return }
        busy = true
        let start = Date()
        rpc.async {
            let reading = try? self.readServer()
            DispatchQueue.main.async {
                self.busy = false
                if reading != nil && self.latest <= start { self.latest = start }
                if self.latest <= start {
                    self.receive(reading, reading == nil ? "Live unavailable" : "Codex app-server")
                }
            }
        }
    }

    private func readServer() throws -> Reading? {
        let process = Process()
        var env = ProcessInfo.processInfo.environment
        let path = (env["PATH"] ?? "") + ":/opt/homebrew/bin:/usr/local/bin:/Applications/Codex.app/Contents/Resources"
        env["PATH"] = path
        process.environment = env
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["codex","app-server"]
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let timeout = DispatchWorkItem {
            if process.isRunning { process.terminate() }

        }
        DispatchQueue.global().asyncAfter(deadline: .now()+12, execute: timeout)
        defer {
            timeout.cancel()
            try? input.fileHandleForWriting.close()
            if process.isRunning { process.terminate() }
        }
        func send(_ message: String) throws {
            try input.fileHandleForWriting.write(contentsOf: Data((message+"\n").utf8))
        }
        try send(#"{"id":1,"method":"initialize","params":{"clientInfo":{"name":"skydive_meter","version":"1.0"}}}"#)
        var buffer = Data()
        while true {
            let bytes = output.fileHandleForReading.availableData
            if bytes.isEmpty { return nil }
            buffer.append(bytes)
            while let index = buffer.firstIndex(of: 10) {
                let line = buffer.prefix(upTo: index)
                buffer.removeSubrange(...index)
                guard let json = try? JSONSerialization.jsonObject(with: line) as? [String:Any],
                      let id = json["id"] as? Int else { continue }
                guard let result = json["result"] else { return nil }
                if id == 1 {
                    try send(#"{"method":"initialized"}"#)
                    try send(#"{"id":2,"method":"account/rateLimits/read","params":{}}"#)
                } else if id == 2 { return Reading.weekly(result) }
            }
        }
    }

    func watch() {
        logs.async {
            let fm = FileManager.default
            let date = DateFormatter()
            date.locale = Locale(identifier: "en_US_POSIX")
            date.dateFormat = "yyyy/MM/dd"
            let root = fm.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions")
            var files = [(URL,Date)]()
            for day in [0,-1] {
                let folder = root.appendingPathComponent(date.string(from: Calendar.current.date(byAdding: .day,value: day,to: Date())!))
                for url in (try? fm.contentsOfDirectory(at: folder,includingPropertiesForKeys: [.contentModificationDateKey])) ?? [] {
                    guard url.lastPathComponent.hasPrefix("rollout-"), url.pathExtension == "jsonl",
                          let modified = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { continue }
                    files.append((url,modified))
                }
            }
            for (url,modified) in files.sorted(by: { $0.1 < $1.1 }).suffix(8) {
                guard let handle = try? FileHandle(forReadingFrom: url) else { continue }
                defer { try? handle.close() }
                guard let end = try? handle.seekToEnd(), end != self.offsets[url] else { continue }
                let old = self.offsets[url] ?? 0
                let start = max(old > end ? 0 : old, end > 524288 ? end-524288 : 0)
                try? handle.seek(toOffset: start)
                guard let data = try? handle.read(upToCount: Int(end-start)) else { continue }
                self.offsets[url] = start+UInt64(data.count)
                var buffer = start == old ? self.partial[url] ?? Data() : Data()
                buffer.append(data)
                guard let newline = buffer.lastIndex(of: 10) else {
                    self.partial[url] = Data(buffer.suffix(524288))
                    continue
                }
                self.partial[url] = Data(buffer.suffix(from: newline+1))
                for line in buffer[..<newline].split(separator: 10).reversed() {
                    guard let reading = Reading.session(Data(line)), (reading.reset ?? .distantFuture) > Date() else { continue }
                    DispatchQueue.main.async {
                        if modified > self.latest {
                            self.latest = modified
                            self.receive(reading,"Local session")
                        }
                    }
                    break
                }
            }
        }
    }
}

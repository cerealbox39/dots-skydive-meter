import Foundation

public struct Reading: Equatable {
    public let left: Int
    public let reset: Date?
    public init(left: Int, reset: Date?) {
        self.left = left
        self.reset = reset
    }

    public static func weekly(_ value: Any) -> Reading? {
        guard let obj = value as? [String:Any] else { return nil }
        if (obj["windowDurationMins"] ?? obj["window_minutes"]) as? NSNumber == 10080,
           let used = ((obj["usedPercent"] ?? obj["used_percent"]) as? NSNumber)?.doubleValue {
            let reset = ((obj["resetsAt"] ?? obj["resets_at"]) as? NSNumber)?.doubleValue
            return Reading(left: Int(max(0,min(100,100-used)).rounded()),
                           reset: reset.map { Date(timeIntervalSince1970: $0) })
        }
        for key in ["rateLimits","codex","primary","secondary","rateLimitsByLimitId"] {
            if let child = obj[key], let result = weekly(child) { return result }
        }
        return nil
    }

    public static func session(_ data: Data) -> Reading? {
        guard let event = try? JSONSerialization.jsonObject(with: data) as? [String:Any],
              event["type"] as? String == "event_msg",
              let payload = event["payload"] as? [String:Any],
              payload["type"] as? String == "token_count",
              let limits = payload["rate_limits"] else { return nil }
        return weekly(limits)
    }
}

public struct History {
    public init() {}
    private var samples = [(Date,Int)]()
    public private(set) var drop = 0
    public var minutes: Int? {
        guard let first = samples.first, let last = samples.last, first.1 > last.1,
              last.0 > first.0 else { return nil }
        return Int(ceil(last.0.timeIntervalSince(first.0)*Double(last.1)/Double(first.1-last.1)/60))
    }
    public mutating func record(_ left: Int, at now: Date) {
        if let previous = samples.last?.1 {
            if left == previous { return }
            if left > previous { samples.removeAll() }
        }
        drop = (samples.last?.1 ?? left)-left
        samples.append((now,left))
        samples = Array(samples.suffix(6))
    }
}

import SwiftUI
import Carbon

private let keys = [kVK_ANSI_S,kVK_ANSI_D]

@main
final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static let shared = App()
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.delegate = shared
        app.run()
    }

    let m = Meter()
    let feed = Feed()
    var window: NSWindow!
    var item: NSStatusItem!
    var shortcuts = [EventHotKeyRef]()
    var failures = [String]()
    var ticks = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        window = NSWindow(contentRect: NSScreen.main!.visibleFrame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.hasShadow = false
        window.backgroundColor = .clear
        window.ignoresMouseEvents = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary]
        window.contentView = NSHostingView(rootView: Overlay(m: m))
        registerKeys()
        feed.receive = { [weak self] reading, label in
            self?.m.accept(reading,label)
            self?.sync()
        }
        if CommandLine.arguments.contains("--dots-demo") {
            m.toggleDemo()
            m.change(96)
        }
        tick()
        Timer.scheduledTimer(withTimeInterval: 1,repeats: true) { [weak self] _ in self?.tick() }
    }

    func tick() {
        if ticks%25 == 0 { feed.poll() }
        feed.watch()
        ticks += 1
        let time = Date.timeIntervalSinceReferenceDate
        if let first = m.flights.queue.first, first.departure <= time {
            m.flights.retire(at: time)
        }
        m.refreshClock()
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if m.reduce != reduce { m.reduce = reduce }
        sync()
    }

    func obscured(_ screen: NSScreen) -> Bool {
        if CGDisplayIsInMirrorSet(CGMainDisplayID()) != 0 { return true }
        let apps = NSWorkspace.shared.runningApplications
        if apps.contains(where: { ["screensharingd","ARDAgent"].contains($0.localizedName ?? "") }) { return true }
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else { return false }
        let frame = CGRect(x: screen.frame.minX,y: NSScreen.screens[0].frame.maxY-screen.frame.maxY,
                           width: screen.frame.width,height: screen.frame.height)
        return windows.contains { row in
            if let owner = row[kCGWindowOwnerName as String] as? String, ["screensharingd","ScreenSharingAgent","SSMenuAgent","zoom.us Floating Video Window"].contains(owner) { return true }
            guard row[kCGWindowOwnerPID as String] as? Int32 == pid,
                  row[kCGWindowLayer as String] as? Int == 0,
                  let dict = row[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict as CFDictionary) else { return false }
            return bounds.contains(frame)
        }
    }

    func sync() {
        item.button?.title = m.known ? "🪂 \(m.left)%\(m.demo ? " D" : "")" : "🪂 —"
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? NSScreen.main else { return }
        if !m.known || m.hidden || (m.safety && obscured(screen)) {
            window.orderOut(nil)
            return
        }
        if window.frame != screen.visibleFrame { window.setFrame(screen.visibleFrame, display: true) }
        if !window.isVisible { window.orderFrontRegardless() }
    }

    func registerKeys() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,event,_ in
            var key = EventHotKeyID(signature: 0,id: 0)
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID), nil, numericCast(MemoryLayout<EventHotKeyID>.size), nil, &key)
            if status == noErr {
                let command = Int(key.id)
                DispatchQueue.main.async { App.shared.performCommand(command) }
            }
            return status
        },1,&spec,nil,nil)
        for (i,code) in keys.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: 0x534B5944,id: UInt32(i == 0 ? 1 : 3))
            if RegisterEventHotKey(UInt32(code),UInt32(cmdKey|shiftKey),id,GetApplicationEventTarget(),0,&ref) == noErr, let ref {
                shortcuts.append(ref)
            } else { failures.append(["S","D"][i]) }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.autoenablesItems = false
        add("Skydive Meter Dots 2.2")
        func add(_ text: String,_ tag: Int = 0,_ checked: Bool = false,_ enabled: Bool = true) {
            let row = NSMenuItem(title: text,action: #selector(selectRow(_:)),keyEquivalent: "")
            row.target = self
            row.tag = tag
            row.state = checked ? .on : .off
            row.isEnabled = enabled && tag > 0
            menu.addItem(row)
        }
        add("\(m.source) · \(m.resetText)")
        if m.known { add(m.telemetry) }
        add("Refresh Usage",4)
        if !failures.isEmpty { add("Shortcut unavailable · "+failures.joined(separator: ", ")) }
        menu.addItem(.separator())
        add(m.hidden ? "Show Overlay   ⇧⌘S" : "Hide Overlay   ⇧⌘S",1)
        menu.addItem(.separator())
        add("Always On",5,!m.pulse)
        add("Prompt Pulse Only",6,m.pulse)
        add("Auto-Hide During Sharing or Full Screen",8,m.safety)
        add("Sound Effects",9,m.sound)
        menu.addItem(.separator())
        add("Demo Mode",13,m.demo)
        add("Drop 1 Point   ⇧⌘D",3,false,m.demo)
        add("Drop 3 Points",7,false,m.demo)
        add("Jump to 50%",14,false,m.demo)
        add("Jump to 0% (Touchdown)",15,false,m.demo)
        add("Reset to 100%",16,false,m.demo)
        menu.addItem(.separator())
        add("Quit Skydive Meter Dots",17)
    }

    @objc func selectRow(_ row: NSMenuItem) { performCommand(row.tag) }
    func performCommand(_ tag: Int) {
        switch tag {
        case 1: m.hidden.toggle()
        case 3 where m.demo: m.change(max(0,m.left-1))
        case 4: feed.poll()
        case 5,6: m.pulse = tag == 6
        case 7 where m.demo: m.change(max(0,m.left-3))
        case 8: m.safety.toggle()
        case 9: m.sound.toggle()
        case 13: m.toggleDemo()
        case 15 where m.demo:
            if m.left > 4 { m.change(4, fresh: true) }
            m.change(0)
        case 14,16: if m.demo { m.change(tag == 14 ? 50 : 100, fresh: true) }
        case 17: NSApp.terminate(nil)
        default: return
        }
        if [1,5,6,8].contains(tag) { m.reveal() }
        sync()
    }
}

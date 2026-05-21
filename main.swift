import AppKit
import Foundation
import SystemConfiguration

// MARK: - 网速监控核心逻辑
class NetworkMonitor {
    private var lastBytesIn: UInt64 = 0
    private var lastBytesOut: UInt64 = 0
    private var lastTime: Date = Date()
    
    init() {
        (lastBytesIn, lastBytesOut) = getNetworkBytes()
    }
    
    private func getNetworkBytes() -> (UInt64, UInt64) {
        var bytesIn: UInt64 = 0
        var bytesOut: UInt64 = 0
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return (0, 0) }
        defer { freeifaddrs(ifaddr) }
        
        for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
            let flags = Int32(ptr.pointee.ifa_flags)
            let addr = ptr.pointee.ifa_addr.pointee
            if (flags & IFF_UP) == 0 || (flags & IFF_LOOPBACK) != 0 { continue }
            if addr.sa_family == UInt8(AF_LINK) {
                if let data = ptr.pointee.ifa_data {
                    let ifData = data.assumingMemoryBound(to: if_data.self)
                    bytesIn += UInt64(ifData.pointee.ifi_ibytes)
                    bytesOut += UInt64(ifData.pointee.ifi_obytes)
                }
            }
        }
        return (bytesIn, bytesOut)
    }
    
    func getSpeedFormatted() -> (download: String, upload: String) {
        let (currentIn, currentOut) = getNetworkBytes()
        let now = Date()
        let timeInterval = now.timeIntervalSince(lastTime)
        
        guard timeInterval > 0 else { return ("0.0 B/s", "0.0 B/s") }
        
        let speedIn = Double(currentIn >= lastBytesIn ? currentIn - lastBytesIn : 0) / timeInterval
        let speedOut = Double(currentOut >= lastBytesOut ? currentOut - lastBytesOut : 0) / timeInterval
        
        lastBytesIn = currentIn
        lastBytesOut = currentOut
        lastTime = now
        
        return (formatBytes(speedIn), formatBytes(speedOut))
    }
    
    private func formatBytes(_ bytesPerSecond: Double) -> String {
        let tokens = ["B/s", "KB/s", "MB/s", "GB/s"]
        var speed = bytesPerSecond
        var order = 0
        while speed >= 1024 && order < tokens.count - 1 {
            order += 1
            speed /= 1024
        }
        return String(format: "%.1f %@", speed, tokens[order])
    }
}

// MARK: - 菜单栏应用代理对象
class AppDelegate: NSObject, NSApplicationDelegate {
    // 关键改动：这里不再用 .variableLength(自适应)，而是直接指定 155 像素的固定宽度框
    let statusItem = NSStatusBar.system.statusItem(withLength: 155.0)
    let monitor = NetworkMonitor()
    var timer: Timer?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        if let button = statusItem.button {
            // 文字在 155 像素的框里水平居中对齐，两边变动时不再会引起整体抖动
            button.alignment = .center
            button.title = "↑ 0.0 KB/s   ↓ 0.0 KB/s"
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        }
        
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "网络监视器 v1.2", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateSpeed()
        }
    }
    
    private func updateSpeed() {
        let (down, up) = monitor.getSpeedFormatted()
        if let button = statusItem.button {
            button.title = "↑ \(up)   ↓ \(down)"
        }
    }
}

// MARK: - 启动入口
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
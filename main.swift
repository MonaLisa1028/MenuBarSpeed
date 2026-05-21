import AppKit
import Foundation
import SystemConfiguration

// MARK: - 网速监控核心逻辑（测速软件对标版）
class NetworkMonitor {
    private var lastBytesIn: UInt64 = 0
    private var lastBytesOut: UInt64 = 0
    private var lastTime: Date = Date()
    
    init() {
        (lastBytesIn, lastBytesOut) = getNetworkBytes()
    }
    
    // 从系统底层内核获取最原始的字节数 (Bytes)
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
        
        guard timeInterval > 0 else { return ("0.0 KB/s", "0.0 KB/s") }
        
        // 严格计算每秒产生的原始字节数 (Bytes/s)
        let speedInBytes = Double(currentIn >= lastBytesIn ? currentIn - lastBytesIn : 0) / timeInterval
        let speedOutBytes = Double(currentOut >= lastBytesOut ? currentOut - lastBytesOut : 0) / timeInterval
        
        lastBytesIn = currentIn
        lastBytesOut = currentOut
        lastTime = now
        
        return (formatBytes(speedInBytes), formatBytes(speedOutBytes))
    }
    
    // 🎯 对标专业测速软件的换算函数：严格除以 1024，百分位自动四舍五入
    private func formatBytes(_ bytesPerSecond: Double) -> String {
        let kbBlock: Double = 1024.0
        let mbBlock: Double = 1024.0 * 1024.0
        
        if bytesPerSecond < mbBlock {
            // 第一、二档：小于 1MB (1,048,576 字节)，一律除以 1024.0 转成 KB/s
            // 此时哪怕小于 1KB，也会精准算出 0.x KB/s
            let speedInKB = bytesPerSecond / kbBlock
            return String(format: "%.1f KB/s", speedInKB)
        } else {
            // 第三档：大于等于 1MB 以后，连续除以两次 1024.0 转成 MB/s，且在此封顶
            let speedInMB = bytesPerSecond / mbBlock
            return String(format: "%.1f MB/s", speedInMB)
        }
    }
}

// MARK: - 菜单栏应用代理对象
class AppDelegate: NSObject, NSApplicationDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: 155.0)
    let monitor = NetworkMonitor()
    var timer: Timer?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        if let button = statusItem.button {
            button.alignment = .center
            button.title = "↑ 0.0 KB/s   ↓ 0.0 KB/s"
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        }
        
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "网络监视器 v2.1 • 标准测速版", action: nil, keyEquivalent: ""))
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
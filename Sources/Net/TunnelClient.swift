//
//  TunnelClient.swift
//  CKReplayClone
//
//  真通道层（可选接入）。
//
//  原 App 的事实（逆向结论）：
//    - 主二进制里唯一的网络地址是 127.0.0.1（0x10008e840）和 https://127.0.0.1:（0x100091400）
//    - PlugIns/CK_Packet.appex 是 wireguard-go（golang.zx2c4.com/wireguard / blake2s / zx2c4.com）
//    - 节点由服务器下发的 CK_LiveNodeProfile 提供，字段名取自反射表：
//        server / clientIPv4 / dnsIPv4 / expiry / echo / https / timeout / permission
//        detail / profile / missingExtension / identifier
//    - 客户端拿到 profile 后在本地起 NEVPN 隧道，再经 https://127.0.0.1:port 拉帧
//
//  这个复刻版不打包 NetworkExtension（企业证书拿不到该权限时也能装），
//  所以下面把 profile 结构与握手流程写成可读的接口，方便你接自己的节点。
//  接法：填好 NodeProfile -> TunnelFrameSource.start() -> Dashboard 就会用真数据。
//

import Foundation
import NetworkExtension

/// 原 App：CK_LiveNodeProfile
struct NodeProfile: Codable {
    var server: String        // 对端地址（IP 或域名）
    var clientIPv4: String    // 隧道内本端地址
    var dnsIPv4: String
    var expiry: Int64         // 绝对秒
    var echo: Bool            // 节点回环自检
    var https: Bool           // 自有 HTTPS 自检
    var timeout: Int
    var permission: String    // VPN 签名权限
    var detail: String
    var profile: String       // base64 的 WireGuard 配置
    var missingExtension: String
    var identifier: String    // bundle id 校验
}

enum TunnelError: Error, LocalizedError {
    case permission            // 请检查系统授权及主程序和扩展的 VPN 签名权限
    case identifierMismatch    // VPN 扩展与主程序包名不匹配
    case missingExtension      // 未找到 VPN 扩展，请保留 CK_Packet.appex 并一起签名
    case echoFailed            // 默认节点回环验证失败
    case httpsFailed           // VPN 回环已通过，但自有 HTTPS 服务验证失败
    case timeout               // 默认节点连接超时
    case expired               // 默认节点配置不正确或已到期

    var errorDescription: String? {
        switch self {
        case .permission: return "请检查系统授权及主程序和扩展的 VPN 签名权限"
        case .identifierMismatch: return "VPN 扩展与主程序包名不匹配"
        case .missingExtension: return "未找到 VPN 扩展，请保留 CK_Packet.appex 并一起签名"
        case .echoFailed: return "默认节点回环验证失败"
        case .httpsFailed: return "VPN 回环已通过，但自有 HTTPS 服务验证失败"
        case .timeout: return "默认节点连接超时"
        case .expired: return "默认节点配置不正确或已到期"
        }
    }
}

/// 从服务器拿 profile。原 App 这一步在 rA_Xi7ny_Node（0x1000603B0）里，
/// 且必须先过 Activate（0x100060B68）拿到会话。
/// 复刻版没有会话，所以这里只留一个「你自己填」的入口。
final class NodeProvider {
    static let shared = NodeProvider()

    /// 填你的节点配置。留空则仪表盘走 MockFeed。
    var profile: NodeProfile? = nil

    func load() -> NodeProfile? { profile }
}

/// 真正的帧源。流程：装 profile -> 起 NEVPN -> 连 127.0.0.1 -> 循环读 Frame
final class TunnelFrameSource: FrameSource {
    var onFrame: ((GameFrame) -> Void)?
    var onStatus: ((String) -> Void)?

    private var manager: NETunnelProviderManager?
    private var session: URLSession?
    private var task: URLSessionWebSocketTask?
    private var running = false

    private let host = "127.0.0.1"

    func start() {
        guard let profile = NodeProvider.shared.load() else {
            onStatus?("未配置节点")
            return
        }
        running = true
        install(profile)
    }

    func stop() {
        running = false
        task?.cancel(with: .normalClosure, reason: nil)
        task = nil
        session?.invalidateAndCancel()
        session = nil
        manager?.connection.stopVPNTunnel()
        onStatus?("已断开节点")
    }

    // MARK: 装配置

    private func install(_ p: NodeProfile) {
        NETunnelProviderManager.loadAllFromPreferences { [weak self] list, _ in
            guard let self = self else { return }
            let mgr = list?.first ?? NETunnelProviderManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = p.identifier.isEmpty
                ? "com.raxiny.ck.v2.CK_Packet"
                : p.identifier
            proto.serverAddress = p.server
            proto.providerConfiguration = [
                "profile": p.profile,
                "clientIPv4": p.clientIPv4,
                "dnsIPv4": p.dnsIPv4
            ]
            mgr.protocolConfiguration = proto
            mgr.localizedDescription = "CK_Replay"
            mgr.isEnabled = true
            mgr.saveToPreferences { err in
                if err != nil {
                    self.onStatus?(TunnelError.permission.errorDescription ?? "")
                    return
                }
                mgr.loadFromPreferences { _ in
                    do {
                        try mgr.connection.startVPNTunnel()
                        self.onStatus?("隧道已启动，等待回环")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                            self.probeEcho(p)
                        }
                    } catch {
                        self.onStatus?(TunnelError.permission.errorDescription ?? "")
                    }
                }
            }
        }
    }

    /// 原 App：CK_NodeEcho / CK_NodeHTTPS 的健康检查
    private func probeEcho(_ p: NodeProfile) {
        let port = 443
        guard let url = URL(string: "https://" + host + ":" + String(port) + "/echo") else { return }
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = TimeInterval(max(3, p.timeout))
        let s = URLSession(configuration: cfg)
        session = s
        s.dataTask(with: url) { [weak self] data, _, err in
            guard let self = self else { return }
            if err != nil {
                self.onStatus?(TunnelError.echoFailed.errorDescription ?? "")
                return
            }
            if p.https {
                self.openStream(port: port)
            } else {
                self.onStatus?("回环通过")
                self.openStream(port: port)
            }
        }.resume()
    }

    /// 循环拉帧。原 App 是 Ra_x1ny_Frames（0x100060F78，async -> Data），
    /// 这里用 WebSocket 保持长连接。
    private func openStream(port: Int) {
        guard let url = URL(string: "wss://" + host + ":" + String(port) + "/frames") else { return }
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 5
        let s = URLSession(configuration: cfg)
        session = s
        let t = s.webSocketTask(with: url)
        task = t
        t.resume()
        receiveLoop(t)
    }

    private func receiveLoop(_ t: URLSessionWebSocketTask) {
        guard running else { return }
        t.receive { [weak self] result in
            guard let self = self, self.running else { return }
            switch result {
            case .success(let msg):
                if case let .data(d) = msg, let f = Self.decode(d) {
                    self.onFrame?(f)
                }
                self.receiveLoop(t)
            case .failure:
                self.onStatus?("数据通道中断")
                self.running = false
            }
        }
    }

    /// 帧解码。原 App 的 Frame 是紧凑二进制；这里按 JSON 解，字段与 Models.swift 对齐。
    static func decode(_ d: Data) -> GameFrame? {
        let dec = JSONDecoder()
        return try? dec.decode(GameFrame.self, from: d)
    }
}

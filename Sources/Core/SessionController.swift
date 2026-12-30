//
//  SessionController.swift
//  CKReplayClone
//
//  连接状态机。原 App 是 ConnectionFlow（navigation / page / results / rAX_1ny_Check
//  / ra_X1Ny_Playback / rA_x1Ny_Render）+ CK_Admission（ready / expiresAt / busy /
//  token）+ CK_ServiceClient（Ra_xI7nY_Verify / rA_X1ny_Activate / Ra_x1ny_Frames）。
//
//  这个复刻版把整条卡密/激活链整段删掉：
//    - 没有 verify、没有 submit、没有 expiresAt、没有 token
//    - 启动即 ready = true，直接进 Dashboard
//    - 「连接」只负责把 FrameSource 挂上并开始出帧
//
//  需要真数据时，把 frameSource 换成 TunnelFrameSource（Net/TunnelClient.swift），
//  协议字段与 NodeProfile 已经按原 App 的 JSON 键名预留。
//

import Foundation

enum LinkState: String {
    case idle
    case connecting
    case live
    case failed

    var title: String {
        switch self {
        case .idle: return "待连接"
        case .connecting: return "正在连接"
        case .live: return "已连接"
        case .failed: return "连接异常"
        }
    }

    var subtitle: String {
        switch self {
        case .idle: return "点下方「连接」开始拉取对局画面"
        case .connecting: return "正在建立数据通道…"
        case .live: return "对局数据实时同步中"
        case .failed: return "数据通道断开，可点「重试」"
        }
    }
}

final class SessionController {
    var onFrame: ((GameFrame) -> Void)?
    var onState: ((LinkState, String) -> Void)?
    var onToast: ((String) -> Void)?

    private(set) var state: LinkState = .idle {
        didSet { onState?(state, lastNotice) }
    }
    private var lastNotice: String = ""

    private var source: FrameSource?
    private var frameCount = 0
    private var startedAt = Date()

    /// 卡密系统整段移除后的固定状态：永远已授权。
    var ready: Bool { true }
    var expiryLabel: String { "永久" }

    init() {
        lastNotice = "已就绪"
    }

    func makeSource() -> FrameSource {
        // 换 TunnelFrameSource() 即接真通道
        MockFeed()
    }

    func connect() {
        guard state != .live && state != .connecting else {
            onToast?("已在连接中")
            return
        }
        state = .connecting
        lastNotice = "正在握手"
        startedAt = Date()
        frameCount = 0

        let src = makeSource()
        src.onFrame = { [weak self] f in
            guard let self = self else { return }
            if self.state != .live {
                self.state = .live
                self.lastNotice = "首帧已到达"
            }
            self.frameCount = f.frame
            self.onFrame?(f)
        }
        src.onStatus = { [weak self] s in
            self?.onToast?(s)
        }
        source = src
        src.start()
    }

    func disconnect() {
        source?.stop()
        source = nil
        state = .idle
        lastNotice = "已断开"
        onToast?("已断开对局")
    }

    func retry() {
        source?.stop()
        source = nil
        state = .idle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.connect()
        }
    }
}

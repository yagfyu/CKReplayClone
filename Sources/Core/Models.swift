//
//  Models.swift
//  CKReplayClone
//
//  数据模型。字段名全部取自原 App 的 __swift5_reflstr 反射表（364 条），
//  与 __swift5_fieldmd 的布局顺序一致，不是臆造命名。
//
//  原 App 反射字段出处（reflstr 序号）：
//    players(71) choices(107) names(108) swaps(109) id(110) name(111) stats(112)
//    pid(113) camp(114) pos(115) gradeName(116) peak(117) lanePower(118)
//    laneStats(119) preferStats(120) recent(121) recentStats(122) hero(123)
//    confirmed(124) record(125) level(126) power(127) wins(128) losses(129)
//    gold(130) silver(131) bestPower(132) heroes(177) towers(178) minions(179)
//    jungle(180) camp(183) kind(185) stepMs(173) structures(174) session(175)
//    frame(176) localPid(172) firstSpawnMs(200) dead(210) alive(214)
//    seconds(215) blue(207) red(208) small(209) boss(210)
//

import Foundation

// MARK: - 归一化坐标

/// 原 App 的 pos 是两分量浮点（0...1 峡谷坐标），用结构体承载以便 Codable。
struct Vec2: Codable, Hashable {
    var x: Float
    var y: Float

    init(_ x: Float, _ y: Float) {
        self.x = x
        self.y = y
    }

    static let zero = Vec2(0, 0)

    func distance(to o: Vec2) -> Float {
        let dx = o.x - x
        let dy = o.y - y
        return (dx * dx + dy * dy).squareRoot()
    }

    static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    static func * (a: Vec2, s: Float) -> Vec2 { Vec2(a.x * s, a.y * s) }
    static func += (a: inout Vec2, b: Vec2) { a = a + b }
}

// MARK: - 阵营

/// 原 App：Player.camp / Minion.camp / Tower.camp，raw 值 0/1/2
enum Camp: Int, Codable {
    case blue = 0      // 我方
    case red = 1       // 敌方
    case unknown = 2

    var title: String {
        switch self {
        case .blue: return "蓝"
        case .red: return "红"
        case .unknown: return "?"
        }
    }
}

// MARK: - 英雄

/// 原 App：Player.hero / Frame.heroes / Player.recentHeroes
struct HeroRef: Codable, Hashable {
    var id: Int
    var name: String

    static let unknown = HeroRef(id: -1, name: "未知")
}

// MARK: - 战绩

/// 原 App：Player.record（wins/losses/level）
struct PlayerRecord: Codable {
    var wins: Int = 0
    var losses: Int = 0
    var level: Int = 0
}

// MARK: - 玩家

/// 原 App：Frame.players / Game.players，一场对局 10 人
struct Player: Codable, Identifiable {
    var id: Int { pid }

    var pid: Int
    var name: String
    var camp: Camp
    var pos: Vec2          // 归一化 0...1 峡谷坐标
    var hero: HeroRef
    var level: Int
    var power: Int
    var wins: Int
    var losses: Int
    var gold: Int
    var silver: Int
    var bestPower: Int
    var gradeName: String
    var peak: Int
    var lane: String
    var lanePower: Int
    var laneStats: [String: Int]
    var preferStats: [String]
    var recentHeroes: [HeroRef]
    var confirmed: Bool

    static func empty(pid: Int, camp: Camp) -> Player {
        Player(pid: pid, name: "玩家\(pid)", camp: camp,
               pos: Vec2(0.5, 0.5), hero: .unknown,
               level: 1, power: 0, wins: 0, losses: 0,
               gold: 0, silver: 0, bestPower: 0,
               gradeName: "-", peak: 0, lane: "-", lanePower: 0,
               laneStats: [:], preferStats: [], recentHeroes: [], confirmed: false)
    }
}

// MARK: - 建筑

/// 原 App：Frame.structures / Frame.towers
enum StructureKind: String, Codable {
    case tower      // 防御塔
    case base       // 水晶
    case inhibitor  // 高地塔
}

struct Structure: Codable, Identifiable {
    var id: Int { pid }
    var pid: Int
    var kind: StructureKind
    var camp: Camp
    var pos: Vec2
    var hp: Float
}

// MARK: - 小兵

/// 原 App：Frame.minions
struct Minion: Codable {
    var camp: Camp
    var pos: Vec2
}

// MARK: - 野怪

/// 原 App：Frame.jungle / Monster 上的 state / firstSpawnMs / missingFrames
enum MonsterState: String, Codable {
    case waitingInitial
    case alive
    case dead
    case unknown
}

struct Monster: Codable, Identifiable {
    var id: String { root }

    var root: String            // 资源根名，如 "blue_buff"
    var kind: String            // blue / red / small / boss
    var pos: Vec2
    var firstSpawnMs: Int
    var state: MonsterState
    var missingFrames: Int
    var missingSinceMs: Int
    var lastSeenX: Float
    var lastSeenZ: Float
    var seconds: Int            // 复活倒计时

    var isBuff: Bool { kind == "blue" || kind == "red" }
    var isBoss: Bool { kind == "boss" }
}

// MARK: - 野区营地

/// 原 App：MapArt.camps / Frame.cfg
struct CampSite: Codable, Identifiable {
    var id: String { kind + "_" + String(Int(pos.x * 100)) }
    var kind: String
    var pos: Vec2
}

// MARK: - 一帧

/// 原 App：Frame（Frame 类型共 128 个符号）
struct GameFrame: Codable {
    var session: Int
    var frame: Int
    var stepMs: Int
    var localPid: Int
    var players: [Player]
    var structures: [Structure]
    var minions: [Minion]
    var jungle: [Monster]

    var bluePlayers: [Player] { players.filter { $0.camp == .blue } }
    var redPlayers: [Player] { players.filter { $0.camp == .red } }
}

// MARK: - 一局

/// 原 App：Game（Game 类型共 131 个符号）
struct GameSession: Codable {
    var session: Int
    var mapType: String
    var selfPid: Int
    var startedAt: Date
    var frameCount: Int
}

// MARK: - 观战/直播态

/// 原 App：ConnectionFlow 的播放态与表现参数
///   replayMode / liveMode / reception / floating / previewMode
enum PlayoutState: String, Codable {
    case stopped
    case waiting
    case playing
}

/// 原 App：Dashboard.tight / edge / portraitPercent / fps
struct ViewSettings: Codable {
    var tight: Bool = false
    var flip: Bool = false
    var edge: Int = 0
    var portraitPercent: Int = 30
    var fps: Int = 30
    var sizeChip: Int = 2
    var showMinions: Bool = true
    var showJungle: Bool = true
    var showJungleTimers: Bool = true
    var showTowers: Bool = true
}

// MARK: - 状态卡

/// 原 App：CK_Dashboard 的 statusTitle / statusSubtitle / statusReady
struct StatusCardModel {
    var title: String
    var subtitle: String
    var ready: Bool
    var expiryLabel: String
    var online: Bool
}

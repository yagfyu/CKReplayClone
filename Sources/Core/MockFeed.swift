//
//  MockFeed.swift
//  CKReplayClone
//
//  无卡密、无服务器时的数据源。
//  原 App 这一层是 CK_ServiceClient.Ra_x1ny_Frames（0x100060F78，async -> Data），
//  拿到的二进制按 Frame 解包。这里换成确定性模拟器，产出同样形状的 GameFrame，
//  让地图、玩家列表、状态卡全部动起来。
//

import Foundation

protocol FrameSource: AnyObject {
    var onFrame: ((GameFrame) -> Void)? { get set }
    var onStatus: ((String) -> Void)? { get set }
    func start()
    func stop()
}

final class MockFeed: FrameSource {
    var onFrame: ((GameFrame) -> Void)?
    var onStatus: ((String) -> Void)?

    private var timer: Timer?
    private var tick: Int = 0
    private var session = 20261230
    private var players: [Player] = []
    private var structures: [Structure] = []
    private var jungle: [Monster] = []

    private let heroes: [HeroRef] = [
        HeroRef(id: 105, name: "廉颇"), HeroRef(id: 106, name: "小乔"),
        HeroRef(id: 107, name: "赵云"), HeroRef(id: 108, name: "墨子"),
        HeroRef(id: 109, name: "妲己"), HeroRef(id: 110, name: "嬴政"),
        HeroRef(id: 111, name: "孙尚香"), HeroRef(id: 112, name: "鲁班七号"),
        HeroRef(id: 113, name: "庄周"), HeroRef(id: 114, name: "刘禅"),
        HeroRef(id: 115, name: "高渐离"), HeroRef(id: 116, name: "阿轲"),
        HeroRef(id: 117, name: "钟无艳"), HeroRef(id: 118, name: "孙膑"),
        HeroRef(id: 119, name: "扁鹊"), HeroRef(id: 120, name: "白起"),
        HeroRef(id: 121, name: "芈月"), HeroRef(id: 122, name: "吕布"),
        HeroRef(id: 123, name: "周瑜"), HeroRef(id: 124, name: "甄姬"),
        HeroRef(id: 125, name: "夏侯惇"), HeroRef(id: 126, name: "曹操")
    ]
    private let lanes = ["对抗路", "中路", "发育路", "打野", "游走"]
    private let grades = ["青铜", "白银", "黄金", "铂金", "钻石", "星耀", "王者"]
    private let nicknames = ["影", "风", "雪", "岚", "霆", "岩", "霜", "焰", "渊", "朔"]

    func start() {
        guard timer == nil else { return }
        session = Int(Date().timeIntervalSince1970)
        tick = 0
        buildRoster()
        buildStructures()
        buildJungle()
        onStatus?("模拟对局已连接")
        let t = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.advance()
        }
        timer = t
        RunLoop.main.add(t, forMode: .common)
        onFrame?(makeFrame())
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        onStatus?("已断开模拟对局")
    }

    private func buildRoster() {
        var list: [Player] = []
        for i in 0..<10 {
            let camp: Camp = i < 5 ? .blue : .red
            var p = Player.empty(pid: 1000 + i, camp: camp)
            p.name = nicknames[i] + "·" + String(i + 1)
            p.hero = heroes[i % heroes.count]
            p.level = 1
            p.lane = lanes[i % lanes.count]
            p.gradeName = grades[Int.random(in: 0..<grades.count)]
            p.peak = Int.random(in: 800...4200)
            p.wins = Int.random(in: 40...900)
            p.losses = Int.random(in: 30...800)
            p.bestPower = Int.random(in: 3000...12000)
            p.lanePower = Int.random(in: 300...3000)
            p.laneStats = ["参团": Int.random(in: 10...80), "输出": Int.random(in: 5...45)]
            p.preferStats = ["击杀", "助攻", "经济"]
            p.recentHeroes = Array(heroes.shuffled().prefix(3))
            p.pos = spawnPoint(camp, index: i % 5)
            list.append(p)
        }
        players = list
    }

    private func spawnPoint(_ camp: Camp, index: Int) -> Vec2 {
        let base: Vec2 = camp == .blue ? Vec2(0.12, 0.86) : Vec2(0.88, 0.14)
        let jitter = Vec2(Float(index) * 0.02, Float(index) * -0.015)
        return base + jitter
    }

    private func buildStructures() {
        let towerSpots: [(Camp, Vec2)] = [
            (.blue, Vec2(0.18, 0.78)), (.blue, Vec2(0.22, 0.66)),
            (.blue, Vec2(0.30, 0.52)), (.blue, Vec2(0.10, 0.92)),
            (.red, Vec2(0.82, 0.22)), (.red, Vec2(0.78, 0.34)),
            (.red, Vec2(0.70, 0.48)), (.red, Vec2(0.90, 0.08))
        ]
        var list: [Structure] = []
        for (i, s) in towerSpots.enumerated() {
            let kind: StructureKind = i % 4 == 3 ? StructureKind.base : StructureKind.tower
            let hp: Float = kind == StructureKind.base ? 8000 : 4000
            list.append(Structure(pid: 2000 + i, kind: kind, camp: s.0, pos: s.1, hp: hp))
        }
        structures = list
    }

    private func buildJungle() {
        let spots: [(String, String, Vec2)] = [
            ("blue_buff", "blue", Vec2(0.32, 0.72)),
            ("red_buff", "red", Vec2(0.68, 0.28)),
            ("small_wolf", "small", Vec2(0.26, 0.62)),
            ("small_bird", "small", Vec2(0.40, 0.80)),
            ("boss_tyrant", "boss", Vec2(0.50, 0.62)),
            ("boss_overlord", "boss", Vec2(0.50, 0.38))
        ]
        var list: [Monster] = []
        for (root, kind, pos) in spots {
            list.append(Monster(root: root, kind: kind, pos: pos, firstSpawnMs: 30000,
                                state: MonsterState.alive, missingFrames: 0, missingSinceMs: 0,
                                lastSeenX: pos.x, lastSeenZ: pos.y, seconds: 0))
        }
        jungle = list
    }

    private func advance() {
        tick += 1
        let dt: Float = 0.1

        for i in players.indices {
            var p = players[i]
            let tx = 0.5 + Float(sin(Double(tick) * 0.05 + Double(i))) * 0.35
            let ty = 0.5 + Float(cos(Double(tick) * 0.06 + Double(i))) * 0.35
            let target = Vec2(tx, ty)
            p.pos += (target - p.pos) * dt * 0.6
            p.pos.x = min(max(p.pos.x, 0.02), 0.98)
            p.pos.y = min(max(p.pos.y, 0.02), 0.98)
            if tick % 50 == 0 { p.level = min(p.level + 1, 15) }
            p.power += Int.random(in: 0...3)
            p.gold = p.power * 12
            players[i] = p
        }

        for i in structures.indices where structures[i].hp > 0 {
            if Double.random(in: 0...1) < 0.02 {
                structures[i].hp = max(0, structures[i].hp - Float.random(in: 80...400))
            }
        }

        for i in jungle.indices {
            if jungle[i].state == MonsterState.dead {
                jungle[i].seconds = max(0, jungle[i].seconds - 1)
                if jungle[i].seconds == 0 { jungle[i].state = MonsterState.alive }
            } else if Double.random(in: 0...1) < 0.004 {
                jungle[i].state = MonsterState.dead
                jungle[i].seconds = jungle[i].isBoss ? 120 : 70
            }
        }

        onFrame?(makeFrame())
    }

    private func makeFrame() -> GameFrame {
        var minions: [Minion] = []
        for i in 0..<12 {
            let camp: Camp = i < 6 ? .blue : .red
            let phase = Double(tick) * 0.02 + Double(i)
            let t = Float(fmod(phase, 1.0))
            let start: Float = camp == .blue ? 0.15 : 0.85
            let end: Float = camp == .blue ? 0.85 : 0.15
            let x = start + (end - start) * t
            let y: Float = 0.9 - 0.8 * t
            minions.append(Minion(camp: camp, pos: Vec2(x, y)))
        }
        return GameFrame(session: session, frame: tick, stepMs: 100,
                         localPid: 1000, players: players,
                         structures: structures, minions: minions, jungle: jungle)
    }
}

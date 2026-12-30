//
//  MapCanvasView.swift
//  CKReplayClone
//
//  峡谷画面。原 App 这一层是 Dashboard 的 mapCard + MapArt（54 个符号）
//  + MapControl（31 个符号）+ Monster/Building/Player 图层。
//  坐标全部用归一化 0...1，原 App 的 pos 也是这个量纲。
//
//  绘制顺序与 MapControl.layers 一致：底图 → 营地 → 建筑 → 兵线 → 野怪 → 玩家 → 本机高亮
//

import UIKit

final class MapCanvasView: UIView {
    private(set) var frame: GameFrame?
    var settings = ViewSettings() { didSet { setNeedsDisplay() } }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.075, green: 0.090, blue: 0.070, alpha: 1)
        layer.cornerRadius = Theme.radius
        layer.borderWidth = 1
        layer.borderColor = Theme.stroke.cgColor
        layer.masksToBounds = true
        isOpaque = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(_ f: GameFrame) {
        frame = f
        setNeedsDisplay()
    }

    // MARK: 绘制

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        drawGround(ctx, rect)
        guard let f = frame else { return }
        drawCamps(ctx, rect, f)
        if settings.showTowers { drawStructures(ctx, rect, f) }
        if settings.showMinions { drawMinions(ctx, rect, f) }
        if settings.showJungle { drawJungle(ctx, rect, f) }
        drawPlayers(ctx, rect, f)
    }

    private func point(_ p: Vec2, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + CGFloat(p.x) * rect.width,
                y: rect.minY + CGFloat(p.y) * rect.height)
    }

    private func drawGround(_ ctx: CGContext, _ rect: CGRect) {
        let colors = [UIColor(red: 0.10, green: 0.13, blue: 0.10, alpha: 1).cgColor,
                      UIColor(red: 0.07, green: 0.09, blue: 0.08, alpha: 1).cgColor]
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: colors as CFArray, locations: [0, 1]) {
            ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0),
                                   end: CGPoint(x: rect.width, y: rect.height), options: [])
        }
        // 对角线河道
        ctx.setLineWidth(CGFloat(rect.width * 0.10))
        ctx.setStrokeColor(UIColor(red: 0.13, green: 0.25, blue: 0.32, alpha: 0.55).cgColor)
        ctx.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        ctx.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        ctx.strokePath()

        // 三路兵线
        ctx.setLineWidth(1)
        ctx.setStrokeColor(UIColor(white: 1, alpha: 0.05).cgColor)
        for t in [0.18, 0.5, 0.82] as [CGFloat] {
            ctx.move(to: CGPoint(x: rect.minX, y: rect.maxY * (1 - t) + rect.minY * t))
            ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY * t + rect.minY * (1 - t)))
            ctx.strokePath()
        }
    }

    private func drawCamps(_ ctx: CGContext, _ rect: CGRect, _ f: GameFrame) {
        ctx.setFillColor(UIColor(white: 1, alpha: 0.05).cgColor)
        for m in f.jungle {
            let p = point(m.pos, in: rect)
            ctx.fillEllipse(in: CGRect(x: p.x - 9, y: p.y - 9, width: 18, height: 18))
        }
    }

    private func drawStructures(_ ctx: CGContext, _ rect: CGRect, _ f: GameFrame) {
        for s in f.structures {
            let p = point(s.pos, in: rect)
            let color = s.camp == .blue ? Theme.blueCamp : Theme.redCamp
            let maxHP: Float = s.kind == StructureKind.base ? 8000 : 4000
            let ratio = CGFloat(max(0, min(1, s.hp / maxHP)))
            ctx.setFillColor(color.withAlphaComponent(0.25 + 0.6 * ratio).cgColor)
            let w: CGFloat = s.kind == .base ? 13 : 9
            if s.kind == .base {
                ctx.fill(CGRect(x: p.x - w / 2, y: p.y - w / 2, width: w, height: w))
            } else {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: p.x, y: p.y - w))
                path.addLine(to: CGPoint(x: p.x + w, y: p.y + w))
                path.addLine(to: CGPoint(x: p.x - w, y: p.y + w))
                path.closeSubpath()
                ctx.addPath(path)
                ctx.fillPath()
            }
        }
    }

    private func drawMinions(_ ctx: CGContext, _ rect: CGRect, _ f: GameFrame) {
        for m in f.minions {
            let p = point(m.pos, in: rect)
            ctx.setFillColor((m.camp == .blue ? Theme.blueCamp : Theme.redCamp).withAlphaComponent(0.7).cgColor)
            ctx.fillEllipse(in: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4))
        }
    }

    private func drawJungle(_ ctx: CGContext, _ rect: CGRect, _ f: GameFrame) {
        for m in f.jungle {
            let p = point(m.pos, in: rect)
            let dead = m.state == MonsterState.dead
            ctx.setFillColor((dead ? UIColor(white: 0.4, alpha: 0.35) : Theme.jungle).cgColor)
            let r: CGFloat = m.isBoss ? 8 : 6
            ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
            if dead && settings.showJungleTimers {
                let text = String(m.seconds) + "s"
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: Theme.mono(9, weight: .semibold),
                    .foregroundColor: Theme.warn
                ]
                let size = text.size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: p.x - size.width / 2, y: p.y - r - size.height - 2),
                                        withAttributes: attrs)
            }
        }
    }

    private func drawPlayers(_ ctx: CGContext, _ rect: CGRect, _ f: GameFrame) {
        for p in f.players {
            let pt = point(p.pos, in: rect)
            let color = p.camp == .blue ? Theme.blueCamp : Theme.redCamp
            let isLocal = p.pid == f.localPid
            let r: CGFloat = isLocal ? 9 : 7

            if isLocal {
                ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.85).cgColor)
                ctx.setLineWidth(2)
                ctx.strokeEllipse(in: CGRect(x: pt.x - r - 3, y: pt.y - r - 3,
                                             width: (r + 3) * 2, height: (r + 3) * 2))
            }
            ctx.setFillColor(color.cgColor)
            ctx.fillEllipse(in: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))

            let text = String(p.level)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: Theme.mono(8, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let size = text.size(withAttributes: attrs)
            text.draw(at: CGPoint(x: pt.x - size.width / 2, y: pt.y - size.height / 2),
                      withAttributes: attrs)

            let nameAttrs: [NSAttributedString.Key: Any] = [
                .font: Theme.mono(9),
                .foregroundColor: UIColor(white: 0.92, alpha: 0.9)
            ]
            let n = p.hero.name
            let ns = n.size(withAttributes: nameAttrs)
            (n as NSString).draw(at: CGPoint(x: pt.x - ns.width / 2, y: pt.y + r + 2), withAttributes: nameAttrs)
        }
    }
}

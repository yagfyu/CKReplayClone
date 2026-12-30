//
//  Theme.swift
//  CKReplayClone
//
//  配色与尺寸。原 App 的 Dashboard 是 UIKit 手写布局，深色卡片风，
//  这里按同样的层次重建：底色 / 卡片 / 描边 / 主色 / 状态色。
//

import UIKit

enum Theme {
    static let bg = UIColor(red: 0.055, green: 0.067, blue: 0.086, alpha: 1)
    static let card = UIColor(red: 0.094, green: 0.110, blue: 0.137, alpha: 1)
    static let cardAlt = UIColor(red: 0.129, green: 0.149, blue: 0.180, alpha: 1)
    static let stroke = UIColor(white: 1, alpha: 0.08)
    static let text = UIColor(white: 0.96, alpha: 1)
    static let subtext = UIColor(white: 0.62, alpha: 1)
    static let accent = UIColor(red: 0.36, green: 0.78, blue: 0.98, alpha: 1)
    static let ok = UIColor(red: 0.36, green: 0.86, blue: 0.55, alpha: 1)
    static let warn = UIColor(red: 0.98, green: 0.72, blue: 0.32, alpha: 1)
    static let bad = UIColor(red: 0.96, green: 0.40, blue: 0.42, alpha: 1)
    static let blueCamp = UIColor(red: 0.33, green: 0.66, blue: 0.98, alpha: 1)
    static let redCamp = UIColor(red: 0.96, green: 0.42, blue: 0.40, alpha: 1)
    static let jungle = UIColor(red: 0.66, green: 0.82, blue: 0.52, alpha: 1)

    static let radius: CGFloat = 14
    static let pad: CGFloat = 14
    static let gap: CGFloat = 10

    static func mono(_ size: CGFloat, weight: UIFont.Weight = .regular) -> UIFont {
        UIFont.monospacedSystemFont(ofSize: size, weight: weight)
    }

    static func title(_ size: CGFloat) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: .semibold)
    }

    static func cardStyle(_ v: UIView) {
        v.backgroundColor = card
        v.layer.cornerRadius = radius
        v.layer.borderWidth = 1
        v.layer.borderColor = stroke.cgColor
        v.layer.masksToBounds = true
    }
}

/// 小圆角标签（原 App 的 sizeChips / fpsChips / portraitChips / wsPill 都是这个形态）
final class ChipView: UIView {
    private let label = UILabel()
    var isOn: Bool = false {
        didSet { apply() }
    }

    init(text: String) {
        super.init(frame: .zero)
        label.text = text
        label.font = Theme.mono(11, weight: .medium)
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -9),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5)
        ])
        layer.cornerRadius = 8
        layer.borderWidth = 1
        apply()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setText(_ s: String) { label.text = s }

    private func apply() {
        backgroundColor = isOn ? Theme.accent.withAlphaComponent(0.18) : Theme.cardAlt
        layer.borderColor = (isOn ? Theme.accent.withAlphaComponent(0.55) : Theme.stroke).cgColor
        label.textColor = isOn ? Theme.accent : Theme.subtext
    }
}

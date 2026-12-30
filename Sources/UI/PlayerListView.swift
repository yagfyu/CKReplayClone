//
//  PlayerListView.swift
//  CKReplayClone
//
//  两侧玩家列表。原 App 的 Dashboard 里有 panels / tabs / segments / layers，
//  玩家行用到 Player 的 name / hero / level / power / gold / gradeName / peak /
//  lanePower / laneStats / preferStats / recentHeroes / confirmed。
//

import UIKit

final class PlayerRowCell: UITableViewCell {
    static let reuseID = "PlayerRowCell"

    private let heroLabel = UILabel()
    private let nameLabel = UILabel()
    private let metaLabel = UILabel()
    private let powerLabel = UILabel()
    private let dot = UIView()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear

        dot.layer.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false

        heroLabel.font = Theme.mono(11, weight: .semibold)
        heroLabel.textColor = Theme.text
        nameLabel.font = Theme.mono(11)
        nameLabel.textColor = Theme.subtext
        metaLabel.font = Theme.mono(10)
        metaLabel.textColor = Theme.subtext
        powerLabel.font = Theme.mono(11, weight: .semibold)
        powerLabel.textColor = Theme.accent
        powerLabel.textAlignment = .right

        for v in [dot, heroLabel, nameLabel, metaLabel, powerLabel] {
            v.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(v)
        }

        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 10),
            dot.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),

            heroLabel.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 8),
            heroLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),

            nameLabel.leadingAnchor.constraint(equalTo: heroLabel.leadingAnchor),
            nameLabel.topAnchor.constraint(equalTo: heroLabel.bottomAnchor, constant: 1),

            metaLabel.leadingAnchor.constraint(equalTo: heroLabel.trailingAnchor, constant: 6),
            metaLabel.firstBaselineAnchor.constraint(equalTo: heroLabel.firstBaselineAnchor),

            powerLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            powerLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            powerLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),

            metaLabel.trailingAnchor.constraint(lessThanOrEqualTo: powerLabel.leadingAnchor, constant: -6)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func bind(_ p: Player, isLocal: Bool) {
        dot.backgroundColor = p.camp == .blue ? Theme.blueCamp : Theme.redCamp
        heroLabel.text = p.hero.name
        nameLabel.text = p.name + (isLocal ? "  ★" : "")
        metaLabel.text = "Lv" + String(p.level) + "  " + p.lane + "  " + p.gradeName
        powerLabel.text = String(p.power)
        powerLabel.textColor = isLocal ? Theme.ok : Theme.accent
        contentView.backgroundColor = isLocal ? UIColor(white: 1, alpha: 0.04) : .clear
    }
}

final class PlayerListView: UIView, UITableViewDataSource {
    private let titleLabel = UILabel()
    private let table = UITableView(frame: .zero, style: .plain)
    private var players: [Player] = []
    private var localPid: Int = -1
    private var camp: Camp = .blue

    init(title: String, camp: Camp) {
        super.init(frame: .zero)
        self.camp = camp
        Theme.cardStyle(self)

        titleLabel.text = title
        titleLabel.font = Theme.mono(11, weight: .bold)
        titleLabel.textColor = camp == .blue ? Theme.blueCamp : Theme.redCamp

        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.dataSource = self
        table.rowHeight = 40
        table.register(PlayerRowCell.self, forCellReuseIdentifier: PlayerRowCell.reuseID)

        for v in [titleLabel, table] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 11),
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 9),

            table.leadingAnchor.constraint(equalTo: leadingAnchor),
            table.trailingAnchor.constraint(equalTo: trailingAnchor),
            table.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),
            table.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func update(_ f: GameFrame) {
        localPid = f.localPid
        players = f.players.filter { $0.camp == camp }.sorted { $0.power > $1.power }
        table.reloadData()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        players.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: PlayerRowCell.reuseID, for: indexPath)
        if let c = cell as? PlayerRowCell, indexPath.row < players.count {
            let p = players[indexPath.row]
            c.bind(p, isLocal: p.pid == localPid)
        }
        return cell
    }
}

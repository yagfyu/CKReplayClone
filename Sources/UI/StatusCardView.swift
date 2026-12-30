//
//  StatusCardView.swift
//  CKReplayClone
//
//  顶部状态卡。原 App 的 BuildStatusCard / statusTitle / statusSubtitle / statusReady
//  + expiryLabel + wsPill + liveDot。
//

import UIKit

final class StatusCardView: UIView {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let liveDot = UIView()
    private let wsPill = ChipView(text: "WS")
    private let expiryLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        Theme.cardStyle(self)

        titleLabel.font = Theme.title(15)
        titleLabel.textColor = Theme.text
        subtitleLabel.font = Theme.mono(10)
        subtitleLabel.textColor = Theme.subtext
        subtitleLabel.numberOfLines = 2

        liveDot.layer.cornerRadius = 3
        liveDot.backgroundColor = Theme.subtext

        expiryLabel.font = Theme.mono(10)
        expiryLabel.textColor = Theme.subtext
        expiryLabel.textAlignment = .right

        for v in [titleLabel, subtitleLabel, liveDot, wsPill, expiryLabel] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }

        NSLayoutConstraint.activate([
            liveDot.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 13),
            liveDot.topAnchor.constraint(equalTo: topAnchor, constant: 15),
            liveDot.widthAnchor.constraint(equalToConstant: 6),
            liveDot.heightAnchor.constraint(equalToConstant: 6),

            titleLabel.leadingAnchor.constraint(equalTo: liveDot.trailingAnchor, constant: 7),
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: expiryLabel.leadingAnchor, constant: -8),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            subtitleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -13),
            subtitleLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),

            wsPill.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            wsPill.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),

            expiryLabel.trailingAnchor.constraint(equalTo: wsPill.leadingAnchor, constant: -8),
            expiryLabel.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func bind(_ m: StatusCardModel) {
        titleLabel.text = m.title
        subtitleLabel.text = m.subtitle
        expiryLabel.text = m.expiryLabel
        wsPill.isOn = m.online
        liveDot.backgroundColor = m.ready ? Theme.ok : Theme.warn
    }
}

/// 轻提示。原 App：Dashboard.toast / toastView / toastHideTask
final class ToastView: UIView {
    private let label = UILabel()
    private var hideTask: DispatchWorkItem?

    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor(white: 0.1, alpha: 0.96)
        layer.cornerRadius = 10
        layer.borderWidth = 1
        layer.borderColor = Theme.stroke.cgColor
        alpha = 0

        label.font = Theme.mono(11)
        label.textColor = Theme.text
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ text: String, in host: UIView, duration: TimeInterval = 2.2) {
        label.text = text
        host.addSubview(self)
        translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            centerXAnchor.constraint(equalTo: host.centerXAnchor),
            bottomAnchor.constraint(equalTo: host.safeAreaLayoutGuide.bottomAnchor, constant: -90),
            widthAnchor.constraint(lessThanOrEqualTo: host.widthAnchor, multiplier: 0.86)
        ])
        hideTask?.cancel()
        UIView.animate(withDuration: 0.18) { self.alpha = 1 }
        let task = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.2, animations: { self.alpha = 0 }) { _ in
                self.removeFromSuperview()
            }
        }
        hideTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: task)
    }
}

//
//  DashboardViewController.swift
//  CKReplayClone
//
//  主界面。原 App：CK_Dashboard（0x100014C18 viewDidLoad）
//  结构对应关系：
//    BuildHeader      -> 顶部标题栏（back / title / 设置）
//    BuildStatusCard  -> StatusCardView
//    BuildMapCard     -> MapCanvasView
//    BuildBottomBar   -> 底栏（连接 / 重试 / 断开 / 滑杆 / chips）
//    panels           -> 左右两个 PlayerListView
//    toast            -> ToastView
//
//  卡密页（CK_ActivationPage）在这个版本里整段移除，启动直接进本界面。
//

import UIKit

final class DashboardViewController: UIViewController {

    private let session = SessionController()

    private let header = UIView()
    private let headerTitle = UILabel()
    private let headerSub = UILabel()
    private let gearButton = UIButton(type: .system)

    private let statusCard = StatusCardView()
    private let mapCanvas = MapCanvasView()
    private let blueList = PlayerListView(title: "我方 · 蓝", camp: .blue)
    private let redList = PlayerListView(title: "敌方 · 红", camp: .red)
    private let toast = ToastView()

    private let bottomBar = UIView()
    private let connectButton = UIButton(type: .system)
    private let retryButton = UIButton(type: .system)
    private let stopButton = UIButton(type: .system)
    private let edgeSlider = UISlider()
    private let edgeValue = UILabel()
    private let fpsChips = UIStackView()
    private let sizeChips = UIStackView()

    private var settings = ViewSettings()
    private var fpsOptions = [15, 30, 60, 120]
    private var sizeOptions = ["小", "中", "大"]

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg
        buildHeader()
        buildBody()
        buildBottomBar()
        wireSession()
        applySettings()
        session.connect()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    // MARK: - 顶部

    private func buildHeader() {
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        headerTitle.text = "王者营地"
        headerTitle.font = Theme.title(17)
        headerTitle.textColor = Theme.text
        headerTitle.translatesAutoresizingMaskIntoConstraints = false

        headerSub.text = "对局观战 · 复刻版"
        headerSub.font = Theme.mono(10)
        headerSub.textColor = Theme.subtext
        headerSub.translatesAutoresizingMaskIntoConstraints = false

        gearButton.setTitle("设置", for: .normal)
        gearButton.titleLabel?.font = Theme.mono(11)
        gearButton.tintColor = Theme.accent
        gearButton.addTarget(self, action: #selector(onGear), for: .touchUpInside)
        gearButton.translatesAutoresizingMaskIntoConstraints = false

        header.addSubview(headerTitle)
        header.addSubview(headerSub)
        header.addSubview(gearButton)

        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            header.heightAnchor.constraint(equalToConstant: 50),

            headerTitle.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: Theme.pad),
            headerTitle.topAnchor.constraint(equalTo: header.topAnchor, constant: 4),

            headerSub.leadingAnchor.constraint(equalTo: headerTitle.leadingAnchor),
            headerSub.topAnchor.constraint(equalTo: headerTitle.bottomAnchor, constant: 1),

            gearButton.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -Theme.pad),
            gearButton.centerYAnchor.constraint(equalTo: header.centerYAnchor)
        ])
    }

    // MARK: - 主体

    private func buildBody() {
        statusCard.translatesAutoresizingMaskIntoConstraints = false
        mapCanvas.translatesAutoresizingMaskIntoConstraints = false
        blueList.translatesAutoresizingMaskIntoConstraints = false
        redList.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(statusCard)
        view.addSubview(mapCanvas)
        view.addSubview(blueList)
        view.addSubview(redList)

        NSLayoutConstraint.activate([
            statusCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.pad),
            statusCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.pad),
            statusCard.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 6),

            mapCanvas.leadingAnchor.constraint(equalTo: statusCard.leadingAnchor),
            mapCanvas.trailingAnchor.constraint(equalTo: statusCard.trailingAnchor),
            mapCanvas.topAnchor.constraint(equalTo: statusCard.bottomAnchor, constant: Theme.gap),
            mapCanvas.heightAnchor.constraint(equalTo: mapCanvas.widthAnchor, multiplier: 0.92),

            blueList.leadingAnchor.constraint(equalTo: mapCanvas.leadingAnchor),
            blueList.trailingAnchor.constraint(equalTo: mapCanvas.trailingAnchor),
            blueList.topAnchor.constraint(equalTo: mapCanvas.bottomAnchor, constant: Theme.gap),
            blueList.heightAnchor.constraint(equalToConstant: 150),

            redList.leadingAnchor.constraint(equalTo: blueList.leadingAnchor),
            redList.trailingAnchor.constraint(equalTo: blueList.trailingAnchor),
            redList.topAnchor.constraint(equalTo: blueList.bottomAnchor, constant: Theme.gap),
            redList.heightAnchor.constraint(equalToConstant: 150),
            redList.bottomAnchor.constraint(lessThanOrEqualTo: bottomBar.topAnchor, constant: -Theme.gap)
        ])
    }

    // MARK: - 底栏

    private func buildBottomBar() {
        bottomBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bottomBar)

        stylePrimary(connectButton, title: "连接")
        connectButton.addTarget(self, action: #selector(onConnect), for: .touchUpInside)

        styleSecondary(retryButton, title: "重试")
        retryButton.addTarget(self, action: #selector(onRetry), for: .touchUpInside)

        styleSecondary(stopButton, title: "断开")
        stopButton.addTarget(self, action: #selector(onStop), for: .touchUpInside)

        edgeSlider.minimumValue = 0
        edgeSlider.maximumValue = 100
        edgeSlider.value = Float(settings.portraitPercent)
        edgeSlider.minimumTrackTintColor = Theme.accent
        edgeSlider.addTarget(self, action: #selector(onEdgeChanged), for: .valueChanged)

        edgeValue.font = Theme.mono(10)
        edgeValue.textColor = Theme.subtext
        edgeValue.text = "竖屏 " + String(settings.portraitPercent) + "%"

        fpsChips.axis = .horizontal
        fpsChips.spacing = 6
        fpsChips.distribution = .fillEqually
        for v in fpsOptions {
            let chip = ChipView(text: String(v))
            chip.isOn = v == settings.fps
            let tap = UITapGestureRecognizer(target: self, action: #selector(onFpsTap(_:)))
            chip.addGestureRecognizer(tap)
            chip.tag = v
            fpsChips.addArrangedSubview(chip)
        }

        sizeChips.axis = .horizontal
        sizeChips.spacing = 6
        sizeChips.distribution = .fillEqually
        for (i, s) in sizeOptions.enumerated() {
            let chip = ChipView(text: s)
            chip.isOn = (i + 1) == settings.sizeChip
            let tap = UITapGestureRecognizer(target: self, action: #selector(onSizeTap(_:)))
            chip.addGestureRecognizer(tap)
            chip.tag = i + 1
            sizeChips.addArrangedSubview(chip)
        }

        let buttons = UIStackView(arrangedSubviews: [connectButton, retryButton, stopButton])
        buttons.axis = .horizontal
        buttons.spacing = 8
        buttons.distribution = .fillEqually

        let root = UIStackView(arrangedSubviews: [buttons, edgeSlider, edgeValue, fpsChips, sizeChips])
        root.axis = .vertical
        root.spacing = 8
        root.translatesAutoresizingMaskIntoConstraints = false
        bottomBar.addSubview(root)

        NSLayoutConstraint.activate([
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: Theme.pad),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -Theme.pad),
            bottomBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -6),

            root.leadingAnchor.constraint(equalTo: bottomBar.leadingAnchor),
            root.trailingAnchor.constraint(equalTo: bottomBar.trailingAnchor),
            root.topAnchor.constraint(equalTo: bottomBar.topAnchor),
            root.bottomAnchor.constraint(equalTo: bottomBar.bottomAnchor),

            buttons.heightAnchor.constraint(equalToConstant: 40),
            fpsChips.heightAnchor.constraint(equalToConstant: 28),
            sizeChips.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    private func stylePrimary(_ b: UIButton, title: String) {
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = Theme.title(14)
        b.setTitleColor(Theme.bg, for: .normal)
        b.backgroundColor = Theme.accent
        b.layer.cornerRadius = 10
    }

    private func styleSecondary(_ b: UIButton, title: String) {
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = Theme.mono(12)
        b.setTitleColor(Theme.text, for: .normal)
        b.backgroundColor = Theme.cardAlt
        b.layer.cornerRadius = 10
        b.layer.borderWidth = 1
        b.layer.borderColor = Theme.stroke.cgColor
    }

    // MARK: - 会话

    private func wireSession() {
        session.onFrame = { [weak self] f in
            guard let self = self else { return }
            self.mapCanvas.update(f)
            self.blueList.update(f)
            self.redList.update(f)
        }
        session.onState = { [weak self] st, notice in
            guard let self = self else { return }
            self.refreshStatus(st, notice)
        }
        session.onToast = { [weak self] text in
            guard let self = self else { return }
            self.toast.show(text, in: self.view)
        }
    }

    private func refreshStatus(_ st: LinkState, _ notice: String) {
        statusCard.bind(StatusCardModel(
            title: st.title,
            subtitle: st.subtitle,
            ready: st == .live || st == .idle,
            expiryLabel: session.expiryLabel,
            online: st == .live
        ))
        connectButton.alpha = st == .live ? 0.5 : 1
        retryButton.alpha = st == .idle ? 0.5 : 1
        stopButton.alpha = st == .live || st == .connecting ? 1 : 0.5
    }

    private func applySettings() {
        mapCanvas.settings = settings
        edgeValue.text = "竖屏 " + String(settings.portraitPercent) + "%"
        for (i, v) in fpsOptions.enumerated() where i < fpsChips.arrangedSubviews.count {
            (fpsChips.arrangedSubviews[i] as? ChipView)?.isOn = v == settings.fps
        }
        for (i, _) in sizeOptions.enumerated() where i < sizeChips.arrangedSubviews.count {
            (sizeChips.arrangedSubviews[i] as? ChipView)?.isOn = (i + 1) == settings.sizeChip
        }
    }

    // MARK: - 动作

    @objc private func onConnect() {
        session.connect()
        toast.show("正在连接模拟对局…", in: view, duration: 1.4)
    }

    @objc private func onRetry() {
        session.retry()
        toast.show("已重试", in: view, duration: 1.2)
    }

    @objc private func onStop() {
        session.disconnect()
    }

    @objc private func onEdgeChanged() {
        settings.portraitPercent = Int(edgeSlider.value.rounded())
        applySettings()
    }

    @objc private func onFpsTap(_ g: UITapGestureRecognizer) {
        guard let chip = g.view as? ChipView else { return }
        settings.fps = chip.tag
        applySettings()
        toast.show("刷新率 " + String(chip.tag) + " FPS", in: view, duration: 1.1)
    }

    @objc private func onSizeTap(_ g: UITapGestureRecognizer) {
        guard let chip = g.view as? ChipView else { return }
        settings.sizeChip = chip.tag
        applySettings()
    }

    @objc private func onGear() {
        let sheet = UIAlertController(title: "设置", message: "复刻版 · 无卡密", preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "显示小兵", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.settings.showMinions.toggle()
            self.applySettings()
        })
        sheet.addAction(UIAlertAction(title: "显示野怪", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.settings.showJungle.toggle()
            self.applySettings()
        })
        sheet.addAction(UIAlertAction(title: "显示防御塔", style: .default) { [weak self] _ in
            guard let self = self else { return }
            self.settings.showTowers.toggle()
            self.applySettings()
        })
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = gearButton
            pop.sourceRect = gearButton.bounds
        }
        present(sheet, animated: true)
    }
}

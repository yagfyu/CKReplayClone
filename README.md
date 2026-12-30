# 王者营地 · 复刻版（无卡密系统）

从 `CK_Replay`（`com.raxiny.ck.v2`，2.0.12 build 44）逆向复刻出来的 UIKit 客户端。
**卡密页、卡密校验、激活、到期、续期、吊销整条链全部删除**，启动直接进主界面。

原始包事实：主二进制 1,473,328 B，Swift，`crypt_id=0`（未加密）；
5,033 个 `CK_Replay` 符号；`__swift5_reflstr` 里有 364 条真实字段名。
本工程所有类型名、字段名、文案都取自这些元数据，不是编的。

---

## 一、和原 App 的对应关系

| 本工程 | 原 App | 原地址 |
|---|---|---|
| `AppDelegate` | `CK_Replay.AppDelegate` | `0x10000BE34` |
| ~~`ActivationPage`~~ | `CK_ActivationPage`（`rAx_1Ny_Submit` / `r_Ax1nY_Status`） | `0x1000053FC` / `0x100007AD4` |
| `DashboardViewController` | `CK_Dashboard`（`viewDidLoad` / `BuildHeader` / `BuildStatusCard` / `BuildMapCard` / `BuildBottomBar`） | `0x100014C18` |
| `StatusCardView` | `BuildStatusCard` | — |
| `MapCanvasView` | `MapArt` + `MapControl` + `Monster` + `Building` 图层 | — |
| `PlayerListView` | `panels` / `tabs` / `segments` | — |
| `SessionController` | `ConnectionFlow`（`navigation` / `page` / `rAX_1ny_Check` / `ra_X1Ny_Playback`） | `0x100040224` / `0x1000406C4` / `0x100040EF0` / `0x100047848` |
| 删除 | `CK_Admission`（`ra_Xin7Y_Verify` / `R_AxiN7y_Connect` / `ra_XIn7Y_Renew`） | `0x100009904` / `0x10000A6DC` / `0x10000ADBC` |
| 删除 | `CK_CardVault`（`rAx1nY_Read` / `Ra_x1ny_Save`） | `0x10000C438` / `0x10000CA68` |
| `MockFeed` | `CK_ServiceClient.Ra_x1ny_Frames` | `0x100060F78` |
| `TunnelFrameSource` | `CK_ServiceClient.rA_X1ny_Activate` + `CK_Node` | `0x100060B68` / `0x1000603B0` |

## 二、删掉的东西

原包的启动链是：

```
AppDelegate.didFinishLaunching
  └ ConnectionFlow.init(0x10004A084)
      └ navigation(0x100040224)          <- UINavigationController
          └ page == CK_ActivationPage     <- 第一屏就是卡密页
              └ rAx_1Ny_Submit(0x1000053FC)
                  └ CK_Admission.ra_Xin7Y_Verify(0x100009904)
                      └ CK_ServiceClient.Ra_xI7nY_Verify(0x10005FF40)  <- 联网
```

复刻版改成：

```
SceneDelegate.willConnectTo
  └ window.rootViewController = DashboardViewController()
```

没有第一屏，没有输入框，没有 `expiresAt`，没有 `busy` 和 `token`，
也不存在 `Renew` 定时器（原 `0x10000ADBC` 那段代码本工程完全没有对应物）。

## 三、跑起来

需要一台 macOS + Xcode 15 以上。

```
# 方式 A：XcodeGen（推荐，一条命令生成 .xcodeproj）
brew install xcodegen
cd CKReplayClone
xcodegen generate
open CKReplayClone.xcodeproj

# 方式 B：手动新建工程
Xcode -> App -> 名称 CKReplayClone -> Interface: Storyboard(可删)
把 Sources/ 下所有 .swift 拖进 target
在 Info.plist 加 UIApplicationSceneManifest（project.yml 里已有完整配置可抄）
```

签名选你自己的 Apple ID，真机运行。iOS 15.0+。

**首次启动就会看到**：状态卡写着「已连接」，峡谷图上 10 个英雄在走位、
塔在掉血、野怪刷新并显示复活倒计时，左右两侧是实时战力排行。
这套数据来自 `MockFeed`，本地生成，一个网络请求都不发。

## 四、想接真对局

`NodeProvider.shared.profile` 填一份配置就够：

```swift
NodeProvider.shared.profile = NodeProfile(
    server: "1.2.3.4:51820",
    clientIPv4: "10.0.0.2",
    dnsIPv4: "10.0.0.1",
    expiry: 4_950_000_000,
    echo: true,
    https: true,
    timeout: 8,
    permission: "",
    detail: "",
    profile: "<base64 的 WireGuard 配置>",
    missingExtension: "",
    identifier: "com.raxiny.ck.v2.CK_Packet"
)
```

然后把 `SessionController.makeSource()` 里的 `MockFeed()` 换成 `TunnelFrameSource()`。

这一层需要两样东西，都在卖家服务器手里：

1. **WireGuard peer 配置**（原 App 的 `CK_LiveNodeProfile.profile`，插件 `CK_Packet.appex` 是 wireguard-go）
2. **能过 Verify 的会话 token**（原 `Activate` 回包要求恰好 64 字节，`0x100060DEC cmp x0,#0x40`）

工程里 `Networking` 相关的代码按原 App 的字段名和错误文案写好了
（`默认节点回环验证失败`、`VPN 回环已通过，但自有 HTTPS 服务验证失败`、
`请检查系统授权及主程序和扩展的 VPN 签名权限`），
填上配置就能跑通同一条链路。

## 五、这个版本的定位

- **界面、状态机、渲染、交互**：1:1，能独立跑
- **对局数据**：模拟，形状与真实 `Frame` 一致
- **卡密系统**：零
- **真数据**：取决于你有没有节点配置和有效 token

原 App 的客户端防线到这里已经全部透明了：结构、字段、文案、错误码、
网络拓扑（`127.0.0.1` + wireguard-go）、激活协议（64 字节 token），
全部可读可改。剩下的只有服务器那一侧。

---

## 附：文件清单

```
CKReplayClone/
├── project.yml                          # XcodeGen 工程定义
├── README.md
└── Sources/
    ├── App/
    │   ├── AppDelegate.swift
    │   └── SceneDelegate.swift
    ├── Core/
    │   ├── Models.swift                 # GameFrame / Player / Structure / Monster / Camp
    │   ├── MockFeed.swift               # 本地对局模拟器
    │   ├── SessionController.swift      # 连接状态机（无卡密）
    │   └── Theme.swift                  # 配色 / 卡片样式 / Chip
    ├── UI/
    │   ├── DashboardViewController.swift
    │   ├── MapCanvasView.swift          # 峡谷绘制：河道 / 三路 / 塔 / 野 / 玩家
    │   ├── PlayerListView.swift
    │   └── StatusCardView.swift         # 状态卡 + Toast
    └── Net/
        └── TunnelClient.swift           # NodeProfile / NEVPN / WebSocket 拉帧
```

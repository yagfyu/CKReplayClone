//
//  AppDelegate.swift
//  CKReplayClone
//
//  原 App：AppDelegate.didFinishLaunchingWithOptions（0x10000BE34）
//  原启动链是 ConnectionFlow.init -> navigation -> setRootViewController -> R_ax1ny_Begin，
//  且第一屏就是 CK_ActivationPage（卡密页），Dashboard 靠 navigation 跳。
//
//  复刻版把这条链砍成一行：window.rootViewController = DashboardViewController()。
//  没有 ActivationPage，没有 Begin，没有 verify。
//

import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let cfg = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        cfg.delegateClass = SceneDelegate.self
        return cfg
    }
}

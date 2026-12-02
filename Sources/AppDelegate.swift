//
//  AppDelegate.swift
//  TVApp
//
//  最简结构：AppDelegate 直接建 window，不依赖 SceneDelegate，
//  这样在云端 xcodebuild 编译时兼容性最好。
//

import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        NSSetUncaughtExceptionHandler { exception in
            NSLog("[TVAPP] uncaught: %@", exception.reason ?? "")
        }

        let window = UIWindow(frame: UIScreen.main.bounds)
        let root = HomeViewController()
        let nav = UINavigationController(rootViewController: root)
        nav.navigationBar.barStyle = .black
        nav.navigationBar.tintColor = .white
        nav.navigationBar.prefersLargeTitles = false
        window.rootViewController = nav
        window.makeKeyAndVisible()
        self.window = window

        NSLog("[TVAPP] launched, iOS %@", UIDevice.current.systemVersion)
        return true
    }

    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        NSLog("[TVAPP] memory warning")
    }
}

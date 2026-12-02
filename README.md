# 装到 iPhone 上 —— 两条路，任选

你自己用、免费 7 天签名，那就有两个都能落地的方案。**建议先用方案 A 顶着，同时跑方案 B。**

---

# 方案 A：PWA（已做好，5 分钟，零签名）

> **不需要 Xcode、不需要签名、不会 7 天过期、永久有效。**

## 已经做好的东西

```
tv-pwa/
├── index.html              播放器主体（单文件，15 KB）
├── manifest.webmanifest    PWA 清单
├── sw.js                   离线缓存
├── icons/                  图标（192/512/180/maskable）
└── qrcode.png              扫码图（指向你电脑的地址）
```

功能：源管理（增删改）、HLS/mp4 播放、双击暂停、画中画、全屏、离线打开。

## 安装步骤

1. **电脑上已经起好了服务**（我刚起的，地址见下）
2. **iPhone 连同一个 WiFi**（同一个路由器）
3. **iPhone Safari 打开**：

   ```
   http://192.168.1.5:8080/
   ```

   或者直接扫 `tv-pwa\qrcode.png`（我生成的那张，已指向这个地址）

4. **点底部「分享」→「添加到主屏幕」**
5. 桌面上就有图标了，**点开是全屏的，跟 App 一样**

## 注意

- 电脑关了这个服务就用不了。想永久用，把这个文件夹丢到任意静态托管（GitHub Pages / Vercel / 自己的服务器），改成 https 地址再添加一次，之后电脑关机也能用。
- PWA 在 iOS 上**不能后台播音频**（系统限制），其他都正常。

---

# 方案 B：真 .ipa（7 天签名，需走一次云端编译）

> 因为你没有 Mac，本地编不出 iOS 二进制。用 **GitHub Actions 的免费 macOS 机器** 编。

## 一次性准备

1. 注册 GitHub（免费）：https://github.com/signup
2. 装 **Sideloadly**（Windows 版，用来签名）：https://sideloadly.io/
3. iPhone 用数据线连电脑

## 第 1 步：把工程传上 GitHub

我给你的 `tv-ios/` 文件夹里已经包含全部东西：

```
tv-ios/
├── .github/workflows/build.yml   自动编译配置
├── project.yml                   XcodeGen 工程定义
└── Sources/
    ├── AppDelegate.swift
    ├── AppConfig.swift
    ├── HomeViewController.swift
    ├── PlayerViewController.swift
    └── Info.plist
```

操作：

1. GitHub 网页 → New repository → 名字随便（如 `tv-ios`）→ **Private 或 Public 都行**
2. 点 **uploading an existing file**
3. 把 `tv-ios` 文件夹里的**所有内容**拖进去（包括 `.github` 隐藏目录）
   - 隐藏目录拖不进去的话，用 GitHub Desktop 客户端上传最省事
4. Commit

## 第 2 步：等云端编译

- 传上去后自动开始（`.github/workflows/build.yml` 已配好）
- 到仓库的 **Actions** 标签页看进度，大约 **3~5 分钟**
- 绿勾后，点进那次运行，页面底部 **Artifacts** 里下载：
  - `TVApp-unsigned-ipa` ← **就是它**
- 解压得到 `TVApp-unsigned.ipa`

> 免费额度：私有仓库每月 2000 分钟，公开仓库不限。编一次约 5 分钟，够你用几百次。

## 第 3 步：Sideloadly 签名安装

1. 打开 Sideloadly
2. **IPA 文件**：选刚下载的 `TVApp-unsigned.ipa`
3. **Apple ID**：填你的 Apple ID（普通免费账号即可，不用开发者账号）
4. iPhone 插上电脑，选到你的设备
5. 点 **Start**
6. 提示输入 Apple ID 密码 → 输入
7. 等待 → 完成

## 第 4 步：在 iPhone 上信任

1. 设置 → 通用 → VPN 与设备管理 → 找到你的 Apple ID → **信任**
2. 回桌面打开 App

## 第 5 步：7 天后过期怎么办

免费签名 **7 天到期**，到期后 App 打不开。

重装就行：
- Sideloadly 再点一次 Start（1 分钟）
- 或者用 **AltStore** 自动续签（电脑上装 AltServer，同一 WiFi 下会自动刷新）

---

# 两个方案对比

| | 方案 A（PWA） | 方案 B（.ipa） |
|---|---|---|
| 准备工作 | 无 | GitHub + Sideloadly |
| 时间 | 5 分钟 | 30 分钟（第一次） |
| 签名 | **不需要** | 免费 Apple ID |
| 过期 | **永不过期** | 7 天要重签 |
| 后台播放 | ❌ | ✅ |
| 离线打开 | ✅ | ✅ |
| 电脑关机可用 | 需部署到线上 | ✅ |

---

# 现在就能做的一步

**打开 iPhone Safari，访问：**

```
http://192.168.1.5:8080/
```

**→ 分享 → 添加到主屏幕 → 完事。**

先用这个，方案 B 有空再折腾。

---

# 附：工程说明

## 为什么用 XcodeGen 而不是直接给 .xcodeproj

`.xcodeproj/project.pbxproj` 是 Xcode 生成的二进制式文本，手写容易出错、版本兼容也差。`project.yml` 是纯 YAML，GitHub Actions 里一条命令生成工程，**编译成功率最高**。

## 代码结构

| 文件 | 作用 |
|---|---|
| `AppDelegate.swift` | 入口，建 window + 导航 |
| `AppConfig.swift` | 播放源存 `UserDefaults` |
| `HomeViewController.swift` | 源列表，滑动删除/编辑 |
| `PlayerViewController.swift` | `AVPlayer` 播 HLS，含卡顿重连 |

`AVPlayer` 是 iOS 原生播放器，**m3u8 直接支持**，不需要第三方库——这点比 Android 端用 IJKPlayer 还省事。

## 如果编译失败

到 Actions 里下载 `build-log` artifact，把报错发我，我改。

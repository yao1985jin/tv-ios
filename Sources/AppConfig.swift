//
//  AppConfig.swift
//  播放源本地存储
//

import Foundation

struct Source: Codable, Equatable {
    var id: String
    var name: String
    var url: String
    var group: String = ""
}

final class AppConfig {

    static let shared = AppConfig()
    private let defaults = UserDefaults.standard

    private let kSources = "tvapp.sources.v1"
    private let kLast = "tvapp.last.v1"

    private init() {}

    // MARK: - 播放源

    var sources: [Source] {
        get {
            guard let data = defaults.data(forKey: kSources) else { return [] }
            return (try? JSONDecoder().decode([Source].self, from: data)) ?? []
        }
        set {
            let data = try? JSONEncoder().encode(newValue)
            defaults.set(data, forKey: kSources)
        }
    }

    func addSource(name: String, url: String, group: String = "自定义") -> Source {
        let s = Source(id: UUID().uuidString, name: name, url: url, group: group)
        var list = sources
        list.append(s)
        sources = list
        return s
    }

    func removeSource(id: String) {
        sources = sources.filter { $0.id != id }
        if lastId == id { lastId = nil }
    }

    // MARK: - 上次播放

    var lastId: String? {
        get { defaults.string(forKey: kLast) }
        set { defaults.set(newValue, forKey: kLast) }
    }

    func source(for id: String?) -> Source? {
        guard let id else { return nil }
        return sources.first { $0.id == id }
    }

    // MARK: - 内置源（打包在 App 里，首次启动自动加载）

    func loadBuiltin() -> [Source] {
        guard let url = Bundle.main.url(forResource: "builtin_sources", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
            return []
        }
        return arr.compactMap { dict in
            guard let name = dict["name"] as? String,
                  let u = dict["url"] as? String else { return nil }
            let id = (dict["id"] as? String) ?? UUID().uuidString
            let g = (dict["group"] as? String) ?? ""
            return Source(id: id, name: name, url: u, group: g)
        }
    }

    // MARK: - 默认源（首次启动预置，用户可删）

    func seedIfNeeded() {
        guard sources.isEmpty else { return }
        let builtin = loadBuiltin()
        if !builtin.isEmpty {
            sources = builtin
            return
        }
        _ = addSource(name: "示例（请编辑地址）", url: "https://example.com/live.m3u8")
    }

    /// 恢复内置频道（对应 PWA 的「恢复内置」按钮）
    func restoreBuiltin() -> Int {
        let builtin = loadBuiltin()
        guard !builtin.isEmpty else { return 0 }
        sources = builtin
        lastId = nil
        return builtin.count
    }
}

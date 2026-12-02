//
//  HomeViewController.swift
//  主界面：按分类分组的频道列表 + 搜索 + 添加/编辑/删除
//

import UIKit

final class HomeViewController: UIViewController {

    // MARK: - 数据

    private var allSources: [Source] = []
    private var sections: [(title: String, items: [Source])] = []

    // 分类显示顺序
    private let groupOrder = [
        "央视", "卫视", "4K影视",
        "港澳", "台湾省", "国际",
        "轮播1", "轮播2", "轮播3",
        "自定义"
    ]

    // MARK: - UI

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let searchController = UISearchController(searchResultsController: nil)
    private let emptyLabel = UILabel()
    private var searchText: String = ""

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "TV"
        view.backgroundColor = UIColor(red: 0.043, green: 0.051, blue: 0.071, alpha: 1)

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add, target: self, action: #selector(addSource))
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "恢复内置", style: .plain, target: self, action: #selector(restoreBuiltin))

        setupSearch()
        setupTable()
        setupEmpty()

        AppConfig.shared.seedIfNeeded()
        reload()
    }

    // MARK: - 初始化 UI

    private func setupSearch() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "搜索频道"
        searchController.searchBar.tintColor = .white
        searchController.searchBar.searchBarStyle = .minimal
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = true
        definesPresentationContext = true
    }

    private func setupTable() {
        tableView.backgroundColor = .clear
        tableView.separatorColor = UIColor(white: 0.16, alpha: 1)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.sectionIndexColor = UIColor(red: 0.23, green: 0.56, blue: 0.90, alpha: 1)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func setupEmpty() {
        emptyLabel.text = "还没有播放源\n点右上角 ＋ 添加，或点左上角「恢复内置」"
        emptyLabel.numberOfLines = 0
        emptyLabel.textAlignment = .center
        emptyLabel.textColor = UIColor(white: 0.55, alpha: 1)
        emptyLabel.font = .systemFont(ofSize: 14)
        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
        ])
    }

    // MARK: - 数据

    private func reload() {
        allSources = AppConfig.shared.sources
        rebuildSections()
        tableView.reloadData()
        emptyLabel.isHidden = !allSources.isEmpty
        updateTitle()
    }

    private func rebuildSections() {
        var filtered = allSources

        if !searchText.isEmpty {
            let kw = searchText.lowercased()
            filtered = filtered.filter {
                $0.name.lowercased().contains(kw) || $0.group.lowercased().contains(kw)
            }
        }

        // 按 group 聚合
        var bucket: [String: [Source]] = [:]
        for s in filtered {
            let g = s.group.isEmpty ? "其他" : s.group
            bucket[g, default: []].append(s)
        }

        // 排序：先按预设顺序，其余按字母
        var ordered: [(String, [Source])] = []
        for g in groupOrder {
            if let items = bucket[g], !items.isEmpty {
                ordered.append((g, items))
                bucket.removeValue(forKey: g)
            }
        }
        for g in bucket.keys.sorted() {
            if let items = bucket[g], !items.isEmpty {
                ordered.append((g, items))
            }
        }

        sections = ordered.map { (title: $0.0, items: $0.1) }
    }

    private func updateTitle() {
        if searchText.isEmpty {
            title = "TV · \(allSources.count)"
        } else {
            let n = sections.reduce(0) { $0 + $1.items.count }
            title = "搜索 · \(n)"
        }
    }

    // MARK: - 操作

    @objc private func addSource() {
        presentEditor(source: nil)
    }

    @objc private func restoreBuiltin() {
        let alert = UIAlertController(
            title: "恢复内置频道",
            message: "当前列表会被替换成内置的频道表（含原 App 频道）。",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "恢复", style: .destructive) { [weak self] _ in
            let n = AppConfig.shared.restoreBuiltin()
            self?.reload()
            if n == 0 {
                self?.alert("没有找到内置频道表")
            }
        })
        present(alert, animated: true)
    }

    private func presentEditor(source: Source?) {
        let alert = UIAlertController(
            title: source == nil ? "添加播放源" : "编辑播放源",
            message: nil,
            preferredStyle: .alert)

        alert.addTextField { tf in
            tf.placeholder = "名称"
            tf.text = source?.name
            tf.autocapitalizationType = .none
        }
        alert.addTextField { tf in
            tf.placeholder = "地址，如 https://xxx/live.m3u8"
            tf.text = source?.url
            tf.keyboardType = .URL
            tf.autocapitalizationType = .none
            tf.autocorrectionType = .no
        }

        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "保存", style: .default) { [weak self] _ in
            guard let self else { return }
            let name = alert.textFields?[0].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let url = alert.textFields?[1].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

            guard !url.isEmpty else { return }
            let low = url.lowercased()
            guard low.hasPrefix("http://") || low.hasPrefix("https://") || low.hasPrefix("rtmp://") else {
                self.alert("地址需以 http:// 、https:// 或 rtmp:// 开头")
                return
            }

            if let old = source {
                var list = AppConfig.shared.sources
                if let i = list.firstIndex(where: { $0.id == old.id }) {
                    list[i].name = name.isEmpty ? "未命名" : name
                    list[i].url = url
                    AppConfig.shared.sources = list
                }
            } else {
                _ = AppConfig.shared.addSource(
                    name: name.isEmpty ? "源 \(self.allSources.count + 1)" : name,
                    url: url,
                    group: "自定义")
            }
            self.reload()
        })

        present(alert, animated: true)
    }

    private func alert(_ msg: String) {
        let a = UIAlertController(title: nil, message: msg, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default))
        present(a, animated: true)
    }

    private func play(_ source: Source) {
        AppConfig.shared.lastId = source.id
        let vc = PlayerViewController()
        vc.source = source
        navigationController?.pushViewController(vc, animated: true)
    }
}

// MARK: - UITableViewDataSource / Delegate

extension HomeViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let s = sections[section]
        return "\(s.title)（\(s.items.count)）"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let s = sections[indexPath.section].items[indexPath.row]

        var cfg = UIListContentConfiguration.subtitleCell()
        cfg.text = s.name
        cfg.secondaryText = s.url
        cfg.textProperties.color = .white
        cfg.textProperties.font = .systemFont(ofSize: 15, weight: .medium)
        cfg.secondaryTextProperties.color = UIColor(white: 0.5, alpha: 1)
        cfg.secondaryTextProperties.font = .systemFont(ofSize: 10)
        cfg.secondaryTextProperties.lineBreakMode = .byTruncatingMiddle
        cell.contentConfiguration = cfg

        cell.backgroundColor = UIColor(white: 0.09, alpha: 1)
        cell.accessoryType = (AppConfig.shared.lastId == s.id) ? .detailButton : .none
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        play(sections[indexPath.section].items[indexPath.row])
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {

        let s = sections[indexPath.section].items[indexPath.row]

        let del = UIContextualAction(style: .destructive, title: "删除") { [weak self] _, _, done in
            AppConfig.shared.removeSource(id: s.id)
            self?.reload()
            done(true)
        }

        let edit = UIContextualAction(style: .normal, title: "编辑") { [weak self] _, _, done in
            self?.presentEditor(source: s)
            done(true)
        }
        edit.backgroundColor = UIColor(red: 0.23, green: 0.56, blue: 0.90, alpha: 1)

        return UISwipeActionsConfiguration(actions: [del, edit])
    }
}

// MARK: - 搜索

extension HomeViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        searchText = searchController.searchBar.text?.trimmingCharacters(in: .whitespaces) ?? ""
        rebuildSections()
        tableView.reloadData()
        updateTitle()
    }
}

//
//  PlayerViewController.swift
//  AVPlayer 播放器（iOS 原生支持 HLS）
//

import UIKit
import AVFoundation
import AVKit

final class PlayerViewController: UIViewController {

    var source: Source?

    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    private var statusObs: NSKeyValueObservation?
    private var timeObs: Any?

    private let spinner = UIActivityIndicatorView(style: .large)
    private let msgLabel = UILabel()
    private let titleLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        title = source?.name ?? "播放"

        setupUI()
        start()
    }

    // MARK: - UI

    private func setupUI() {
        spinner.color = .white
        spinner.hidesWhenStopped = true
        spinner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(spinner)

        msgLabel.textColor = .white
        msgLabel.font = .systemFont(ofSize: 14)
        msgLabel.textAlignment = .center
        msgLabel.numberOfLines = 0
        msgLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(msgLabel)

        titleLabel.textColor = UIColor(white: 0.8, alpha: 1)
        titleLabel.font = .systemFont(ofSize: 12)
        titleLabel.text = source?.url
        titleLabel.numberOfLines = 2
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor),

            msgLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            msgLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 50),
            msgLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            msgLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            titleLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])
    }

    // MARK: - 播放

    private func start() {
        guard let s = source, let url = URL(string: s.url) else {
            msgLabel.text = "地址无效"
            return
        }

        spinner.startAnimating()

        let asset = AVURLAsset(url: url, options: [
            "AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": "TVApp/1.0 iOS"]
        ])
        let item = AVPlayerItem(asset: asset)
        item.preferredForwardBufferDuration = 3

        let p = AVPlayer(playerItem: item)
        p.automaticallyWaitsToMinimizeStalling = true
        player = p

        let layer = AVPlayerLayer(player: p)
        layer.frame = view.bounds
        layer.videoGravity = .resizeAspect
        view.layer.insertSublayer(layer, at: 0)
        playerLayer = layer

        statusObs = item.observe(\.status, options: [.new, .initial]) { [weak self] it, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                switch it.status {
                case .readyToPlay:
                    self.spinner.stopAnimating()
                    self.msgLabel.text = nil
                    self.player?.play()
                case .failed:
                    self.spinner.stopAnimating()
                    self.msgLabel.text = "播放失败：\n\(it.error?.localizedDescription ?? "未知错误")"
                default:
                    break
                }
            }
        }

        // 自动重连（直播常见）
        NotificationCenter.default.addObserver(
            self, selector: #selector(onStall(_:)),
            name: .AVPlayerItemPlaybackStalled, object: item)

        timeObs = p.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 5, preferredTimescale: 600), queue: .main) { _ in }

        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    @objc private func onStall(_ note: Notification) {
        // 卡顿时重试
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.player?.play()
        }
    }

    // MARK: - 全屏

    override func viewWillTransition(to size: CGSize,
                                     with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.playerLayer?.frame = self?.view.bounds ?? .zero
        })
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playerLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        player?.pause()
    }

    deinit {
        if let t = timeObs { player?.removeTimeObserver(t) }
        statusObs?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
}

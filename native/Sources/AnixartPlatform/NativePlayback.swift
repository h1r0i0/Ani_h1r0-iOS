#if os(iOS)
import AVKit
import SwiftUI

/// Native playback for authorized, directly playable HTTPS media only.
/// No external extraction or provider bypass. AVKit handles system media controls.
public struct NativePlaybackView: View {
    private let url:URL
    private let resumeAt:Double
    @State private var player:AVPlayer?
    public init(url:URL,resumeAt:Double=0) {
        self.url=url
        self.resumeAt=max(0,resumeAt.isFinite ? resumeAt:0)
    }
    public var body:some View {
        Group {
            if let player { VideoPlayer(player:player) }
            else { ProgressView("Загрузка…") }
        }
        .task(id:url) {
            guard url.scheme=="https",url.host != nil,url.user==nil,url.password==nil else { return }
            player?.pause()
            let next=AVPlayer(url:url)
            player=next
            if resumeAt>0 { await next.seek(to:CMTime(seconds:resumeAt,preferredTimescale:600)) }
            if !Task.isCancelled { next.play() }
        }
        .onDisappear { player?.pause(); player=nil }
    }
}
#endif

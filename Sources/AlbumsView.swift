import SwiftUI

struct AlbumsView: View {
    @EnvironmentObject var singerStore: SingerStore
    @State private var selectedSong: Song?
    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("专辑画册")
                                    .font(.system(size: 36, weight: .black, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                Text("涂鸦封面 · 点开看歌")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            TapeSticker(text: "\(SongData.albums(for: singerStore.singer).count) 张", rotation: 2)
                        }
                        .padding(.top, 12)
                        SingerSwitcher()

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 20) {
                            ForEach(SongData.albums(for: singerStore.singer), id: \.name) { album in
                                NavigationLink {
                                    AlbumDetailView(albumName: album.name, year: album.year, songs: album.songs)
                                } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        DoodleCover(title: album.name, year: album.year, seedSalt: singerStore.singer.rawValue)
                                        Text(album.name)
                                            .font(.system(size: 16, weight: .black, design: .rounded))
                                            .foregroundStyle(Theme.ink)
                                            .lineLimit(1)
                                        Text("\(album.year) · \(album.songs.count) 首")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(Theme.muted)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
        }
    }
}

struct AlbumDetailView: View {
    let albumName: String
    let year: Int
    let songs: [Song]
    @State private var selectedSong: Song?
    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DoodleCover(title: albumName, year: year, seedSalt: songs.first?.singer.rawValue ?? "")
                        .frame(maxWidth: 300)
                        .frame(maxWidth: .infinity)
                    Text(albumName)
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.ink)
                    Text("\(year) · \(songs.first?.singer.name ?? "") · 涂鸦封面为原创绘制")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.muted)
                    ForEach(songs) { song in
                        Button { selectedSong = song } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("《\(song.title)》")
                                        .font(.system(size: 19, weight: .black, design: .rounded))
                                        .foregroundStyle(Theme.ink)
                                    Text("「\(song.segments.first ?? "")」")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Theme.muted)
                                        .lineLimit(1)
                                    Text("作词 \(song.lyricist)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Theme.muted)
                                }
                                Spacer()
                                HeartButton(songID: song.id)
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(Theme.muted)
                            }
                            .padding(16)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle(albumName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedSong) { song in
            SongDetailView(song: song)
        }
    }
}

struct FavoritesView: View {
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var singerStore: SingerStore
    @State private var selectedSong: Song?
    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("收藏")
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(Theme.ink)
                            Text("\(singerStore.singer.name) · 点过的爱心都在这里")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.muted)
                        }
                        .padding(.top, 12)
                        SingerSwitcher()

                        let favs = SongData.songs(for: singerStore.singer).filter { favorites.contains($0.id) }
                        if favs.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "heart")
                                    .font(.system(size: 44))
                                    .foregroundStyle(Theme.orange)
                                Text("还没有收藏\n在歌名旁边点一下爱心")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Theme.muted)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 70)
                        } else {
                            ForEach(favs) { song in
                                Button { selectedSong = song } label: {
                                    HStack(spacing: 14) {
                                        DoodleCover(title: song.album, year: song.year, seedSalt: song.singer.rawValue)
                                            .frame(width: 62, height: 62)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("《\(song.title)》")
                                                .font(.system(size: 19, weight: .black, design: .rounded))
                                                .foregroundStyle(Theme.ink)
                                            Text("「\(song.segments.first ?? "")」")
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(Theme.muted)
                                                .lineLimit(1)
                                            Text("作词 \(song.lyricist) · 《\(song.album)》\(song.year)")
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(Theme.muted)
                                        }
                                        Spacer()
                                        HeartButton(songID: song.id, size: 22)
                                    }
                                    .padding(14)
                                    .background(Theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedSong) { song in
                SongDetailView(song: song)
            }
        }
    }
}

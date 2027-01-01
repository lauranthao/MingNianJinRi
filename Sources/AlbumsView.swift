import SwiftUI

struct AlbumsView: View {
    @EnvironmentObject var singerStore: SingerStore
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var player: PreviewPlayer
    @State private var selectedSong: Song?
    @State private var query = ""

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// 搜专辑名/歌名/作词，当前歌手内
    private var matchedSongs: [Song] {
        guard !trimmedQuery.isEmpty else { return [] }
        let q = trimmedQuery.lowercased()
        return SongData.songs(for: singerStore.singer).filter {
            $0.title.lowercased().contains(q)
                || $0.album.lowercased().contains(q)
                || $0.lyricist.lowercased().contains(q)
        }
    }
    private var matchedAlbums: [(name: String, year: Int, songs: [Song])] {
        let all = SongData.albums(for: singerStore.singer)
        guard !trimmedQuery.isEmpty else { return all }
        let q = trimmedQuery.lowercased()
        return all.filter { album in
            album.name.lowercased().contains(q)
                || album.songs.contains { $0.title.lowercased().contains(q) }
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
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
                        searchBar
                            .frame(maxWidth: 720)
                        if !trimmedQuery.isEmpty {
                            searchResults
                        }

                        // 封面列数随宽度自适应：手机 2 列，duo 展开 3 列，iPad 3-5 列
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: geo.size.width >= 700 ? 190 : 150, maximum: 260), spacing: 18)], spacing: 22) {
                            ForEach(matchedAlbums, id: \.name) { album in
                                NavigationLink {
                                    AlbumDetailView(albumName: album.name, year: album.year, songs: album.songs)
                                } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        DoodleCover(title: album.name, year: album.year, seedSalt: singerStore.singer.rawValue, singerName: singerStore.singer.name)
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
                    .padding(.horizontal, geo.size.width >= 700 ? 28 : 20)
                    .padding(.bottom, 28)
                }
            }
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedSong) { song in
                SongDetailView(song: song)
                .environmentObject(favorites)
                .environmentObject(player)
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.orange)
            TextField("搜专辑名 / 歌名 / 作词", text: $query)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清空搜索")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.card)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }

    @ViewBuilder
    private var searchResults: some View {
        if matchedSongs.isEmpty {
            Text("没找到「\(trimmedQuery)」，换个歌名或专辑名试试。")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.muted)
                .padding(.vertical, 8)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("找到 \(matchedSongs.count) 首 · \(matchedAlbums.count) 张专辑")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.orange)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 12)], spacing: 12) {
                ForEach(matchedSongs.prefix(60)) { song in
                    HStack(spacing: 12) {
                        Button { selectedSong = song } label: {
                            HStack(spacing: 12) {
                                DoodleCover(title: song.album, year: song.year, seedSalt: song.singer.rawValue, singerName: song.singer.name)
                                    .frame(width: 54, height: 54)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("《\(song.title)》")
                                        .font(.system(size: 17, weight: .black, design: .rounded))
                                        .foregroundStyle(Theme.ink)
                                        .lineLimit(1)
                                    Text("《\(song.album)》\(song.year) · 作词 \(song.lyricist)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(Theme.muted)
                                        .lineLimit(1)
                                }
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                        PlayButton(song: song, size: 40)
                        HeartButton(songID: song.id, size: 20)
                    }
                    .padding(12)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                }
                }
                if matchedSongs.count > 60 {
                    Text("只显示前 60 首，关键词再具体一点。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
    }
}

struct AlbumDetailView: View {
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var player: PreviewPlayer
    let albumName: String
    let year: Int
    let songs: [Song]
    @State private var selectedSong: Song?
    var body: some View {
        GeometryReader { geo in
        ZStack {
            PaperBackground()
            ScrollView {
                // 大屏双栏：左封面与专辑信息，右歌单；窄屏上下排
                if geo.size.width >= 820 {
                    HStack(alignment: .top, spacing: 28) {
                        VStack(alignment: .leading, spacing: 14) {
                            cover
                            albumInfo
                        }
                        .frame(width: 320)
                        songList
                    }
                    .padding(28)
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        cover
                            .frame(maxWidth: 300)
                            .frame(maxWidth: .infinity)
                        albumInfo
                        songList
                    }
                    .frame(maxWidth: geo.size.width >= 700 ? 720 : .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(geo.size.width >= 700 ? 28 : 20)
                }
            }
        }
        }
        .navigationTitle(albumName)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedSong) { song in
            SongDetailView(song: song)
            .environmentObject(favorites)
            .environmentObject(player)
        }
    }

    private var cover: some View {
        DoodleCover(title: albumName, year: year, seedSalt: songs.first?.singer.rawValue ?? "", singerName: songs.first?.singer.name ?? "")
    }

    private var albumInfo: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(albumName)
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("\(year) · \(songs.first?.singer.name ?? "") · 涂鸦封面为原创绘制")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.muted)
        }
    }

    private var songList: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(songs) { song in
                HStack(spacing: 12) {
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
                        Image(systemName: "chevron.right")
                            .foregroundStyle(Theme.muted)
                    }
                    }
                    .buttonStyle(.plain)
                    PlayButton(song: song, size: 42)
                    HeartButton(songID: song.id)
                }
                .padding(16)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct FavoritesView: View {
    @EnvironmentObject var favorites: FavoritesStore
    @EnvironmentObject var singerStore: SingerStore
    @EnvironmentObject var player: PreviewPlayer
    @State private var selectedSong: Song?
    @State private var query = ""

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// 搜专辑名/歌名/作词，当前歌手内
    private var matchedSongs: [Song] {
        guard !trimmedQuery.isEmpty else { return [] }
        let q = trimmedQuery.lowercased()
        return SongData.songs(for: singerStore.singer).filter {
            $0.title.lowercased().contains(q)
                || $0.album.lowercased().contains(q)
                || $0.lyricist.lowercased().contains(q)
        }
    }
    private var matchedAlbums: [(name: String, year: Int, songs: [Song])] {
        let all = SongData.albums(for: singerStore.singer)
        guard !trimmedQuery.isEmpty else { return all }
        let q = trimmedQuery.lowercased()
        return all.filter { album in
            album.name.lowercased().contains(q)
                || album.songs.contains { $0.title.lowercased().contains(q) }
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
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
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 14)], spacing: 14) {
                            ForEach(favs) { song in
                                HStack(spacing: 12) {
                                    Button { selectedSong = song } label: {
                                    HStack(spacing: 14) {
                                        DoodleCover(title: song.album, year: song.year, seedSalt: song.singer.rawValue, singerName: song.singer.name)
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
                                    }
                                    }
                                    .buttonStyle(.plain)
                                    PlayButton(song: song, size: 42)
                                    HeartButton(songID: song.id, size: 22)
                                }
                                .padding(14)
                                    .background(Theme.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                            }
                            }
                        }
                    }
                    .padding(.horizontal, geo.size.width >= 700 ? 28 : 20)
                    .padding(.bottom, 28)
                }
            }
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedSong) { song in
                SongDetailView(song: song)
                .environmentObject(favorites)
                .environmentObject(player)
            }
        }
    }
}

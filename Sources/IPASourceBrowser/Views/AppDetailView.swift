import SwiftUI

struct AppDetailView: View {
    let app: SourceApp
    let sourceName: String
    /// Subscription URL of the owning source; decides the image cache group.
    var sourceID: String?

    @StateObject private var downloader = IPADownloader()
    @State private var movedToFiles = false
    @State private var screenshotIndex = 0
    @State private var showScreenshotViewer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                downloadSection
                infoGrid
                if let githubRepo {
                    Link(destination: githubRepo.url) {
                        Label("GitHub 仓库：\(githubRepo.name)", systemImage: "link")
                            .font(.subheadline.weight(.medium))
                    }
                }
                if !app.allScreenshotURLs.isEmpty { screenshots }
                if let description = app.localizedDescription, !description.isEmpty {
                    section(title: "介绍") {
                        Text(description).font(.body)
                    }
                }
                if let notes = app.releaseNotes, !notes.isEmpty {
                    section(title: "最新版本说明") {
                        Text(notes).font(.body)
                    }
                }
                if let versions = app.versions, versions.count > 1 {
                    versionHistory(versions)
                }
                Text("来源：\(sourceName)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle(app.name)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: downloader.savedFileURL) { _, _ in movedToFiles = false }
        .fullScreenCover(isPresented: $showScreenshotViewer) {
            ScreenshotViewer(
                urls: app.allScreenshotURLs,
                startIndex: screenshotIndex,
                cacheSourceURL: sourceID
            )
        }
    }

    // MARK: Sections

    /// Repo page derived from the download URL when the IPA is hosted on
    /// GitHub (github.com/<owner>/<repo>/…). The source format has no
    /// dedicated repo field, so this is the only place it can come from.
    private var githubRepo: (name: String, url: URL)? {
        guard let dl = app.displayDownloadURL,
              let host = dl.host?.lowercased(),
              host == "github.com" || host == "www.github.com" else { return nil }
        let parts = dl.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2,
              let repoURL = URL(string: "https://github.com/\(parts[0])/\(parts[1])")
        else { return nil }
        return ("\(parts[0])/\(parts[1])", repoURL)
    }


    private var header: some View {
        HStack(spacing: 16) {
            AppIconView(urlString: app.iconURL, name: app.name, size: 92, cacheSourceURL: sourceID)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.title2.bold()).lineLimit(2)
                if let subtitle = app.subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                }
                if let developer = app.developerName {
                    Text(developer)
                        .font(.subheadline)
                        .foregroundStyle(Color(hexString: app.tintColor) ?? .accentColor)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var downloadSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            if downloader.isDownloading {
                ProgressView(value: downloader.progress)
                HStack {
                    Text(downloader.statusText ?? String(localized: "正在下载…")).font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    Button("取消", role: .destructive) { downloader.cancel() }
                        .font(.footnote)
                }
            } else {
                Button {
                    if let url = app.displayDownloadURL {
                        downloader.download(from: url, fileName: app.suggestedFileName(for: app.latestVersion))
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.down.circle.fill")
                        Text("下载 IPA · v\(app.displayVersion)")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(hexString: app.tintColor) ?? .accentColor)
                .disabled(app.displayDownloadURL == nil)
            }

            if let error = downloader.errorText {
                Text("下载失败：\(error)")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            if movedToFiles {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    Text("已移到「文件」App，应用内的原件已删除")
                        .font(.footnote)
                }
            } else if let saved = downloader.savedFileURL {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        Group {
                            if downloader.savedIntoCustomFolder {
                                Text("已保存到「文件」App 的所选目录：\(saved.lastPathComponent)")
                            } else {
                                Text("已保存到 \(defaultDownloadsLocationDescription)")
                            }
                        }
                        .font(.footnote)
                    }
                    Button {
                        shareSavedFile(saved)
                    } label: {
                        Label("另存到「文件」App…", systemImage: "square.and.arrow.up")
                            .font(.footnote.weight(.medium))
                    }
                }
            }
        }
    }

    /// Shares the saved file; choosing "Save to Files" in the share sheet
    /// deletes the in-app original afterwards (move semantics). Files that
    /// were downloaded straight into the user's chosen folder are never
    /// deleted — sharing those stays a copy.
    private func shareSavedFile(_ url: URL) {
        FileSharePresenter.present(
            fileURL: url,
            deleteOriginalOnSaveToFiles: !downloader.savedIntoCustomFolder,
            onMoved: { movedToFiles = true }
        )
    }

    private var infoGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            infoItem(title: "版本", value: app.displayVersion)
            infoItem(title: "大小", value: formatBytes(app.displaySize).isEmpty ? "-" : formatBytes(app.displaySize))
            infoItem(title: "发布日期", value: formatDateString(app.latestVersion?.date ?? app.versionDate).isEmpty ? "-" : formatDateString(app.latestVersion?.date ?? app.versionDate))
            infoItem(title: "开发者", value: app.developerName ?? "-")
            infoItem(title: "类别", value: app.category ?? "-")
            infoItem(title: "最低系统", value: app.latestVersion?.minOSVersion.map { "iOS \($0)+" } ?? "-")
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func infoItem(title: LocalizedStringKey, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.subheadline.weight(.medium)).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var screenshots: some View {
        section(title: "预览") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(app.allScreenshotURLs.enumerated()), id: \.offset) { index, url in
                        CachedRemoteImageView(url: url, cacheSourceURL: sourceID)
                            .frame(width: 150, height: 300)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .onTapGesture {
                                screenshotIndex = index
                                showScreenshotViewer = true
                            }
                    }
                }
            }
        }
    }

    private func versionHistory(_ versions: [SourceVersion]) -> some View {
        section(title: "版本历史") {
            VStack(spacing: 0) {
                ForEach(versions) { version in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("v\(version.version)").font(.subheadline.weight(.medium))
                            Text([formatDateString(version.date), formatBytes(version.size?.value)]
                                .filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            if let url = app.downloadURL(for: version) {
                                downloader.download(from: url, fileName: app.suggestedFileName(for: version))
                            }
                        } label: {
                            Image(systemName: "arrow.down.circle")
                                .font(.title3)
                        }
                        .disabled(downloader.isDownloading)
                    }
                    .padding(.vertical, 8)
                    if version.id != versions.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    private func section<Content: View>(title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.title3.bold())
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

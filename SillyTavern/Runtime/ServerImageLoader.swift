import SwiftUI
import UIKit
import WebKit

/// Loads images (avatars, thumbnails, backgrounds) from the connected server with the page's own
/// session, so servers behind accounts or basic auth serve them to native views too.
///
/// The page's cookies go into this loader's own cookie jar and the password is only given in answer to
/// the server's challenge, so URLSession applies the rules on where each may be sent.
@MainActor
final class ServerImageLoader {
    private let baseURL: URL
    private let dataStore: WKWebsiteDataStore
    private let session: URLSession
    private let cookies: HTTPCookieStorage?
    private let responses: URLCache
    private let cache = NSCache<NSURL, UIImage>()
    private var inFlight: [URL: Task<UIImage?, Never>] = [:]
    /// Set when the user signed in to HTTP basic auth, so native image requests can answer it as well.
    var basicAuth: BasicAuthCredential?

    init(baseURL: URL, dataStore: WKWebsiteDataStore) {
        self.baseURL = baseURL
        self.dataStore = dataStore
        // Cookies and credentials of an ephemeral session live in memory, apart from every other server's.
        let configuration = URLSessionConfiguration.ephemeral
        cookies = configuration.httpCookieStorage
        responses = Self.responseCache(for: dataStore.identifier)
        configuration.urlCache = responses
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: configuration)
        cache.countLimit = 300
    }

    /// Images on disk, one folder per saved server, so the lists have their avatars at the next launch.
    private static func responseCache(for server: UUID?) -> URLCache {
        guard let server else { return URLCache(memoryCapacity: 16 << 20, diskCapacity: 0) }
        let folder = URL.cachesDirectory.appending(path: "ServerImages/\(server.uuidString)", directoryHint: .isDirectory)
        return URLCache(memoryCapacity: 16 << 20, diskCapacity: 128 << 20, directory: folder)
    }

    /// Resolves a server-relative path such as `/thumbnail?type=avatar&file=x.png`.
    func url(forServerPath path: String) -> URL? {
        if let absolute = URL(string: path), absolute.scheme != nil {
            return ServerAddress.sameOrigin(absolute, baseURL) ? absolute : nil
        }
        var trimmed = path.hasPrefix("/") ? String(path.dropFirst()) : path
        // SillyTavern hands out some paths unencoded, such as sprites: /characters/Mirelle Vance/joy.png?t=1.
        if URL(string: trimmed) == nil { trimmed = Self.encoded(trimmed) }
        return URL(string: trimmed, relativeTo: baseURL.appendingPathComponent(""))?.absoluteURL
    }

    private static func encoded(_ path: String) -> String {
        let parts = path.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        let route = parts[0].addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? parts[0]
        guard parts.count > 1 else { return route }
        return route + "?" + (parts[1].addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? parts[1])
    }

    func avatarThumbnail(file: String) -> URL? {
        var components = URLComponents()
        components.path = "/thumbnail"
        components.queryItems = [
            URLQueryItem(name: "type", value: "avatar"),
            URLQueryItem(name: "file", value: file),
        ]
        guard let relative = components.string else { return nil }
        return url(forServerPath: relative)
    }

    /// A character's full card art, for profiles and the stage.
    func characterArt(file: String) -> URL? {
        guard let encoded = file.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return url(forServerPath: "/characters/\(encoded)")
    }

    func cachedImage(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async -> UIImage? {
        if let cached = cachedImage(for: url) { return cached }
        if let running = inFlight[url] { return await running.value }
        let task = Task<UIImage?, Never> { [weak self] in
            guard let self else { return nil }
            return await self.fetch(url)
        }
        inFlight[url] = task
        let image = await task.value
        inFlight[url] = nil
        if let image { cache.setObject(image, forKey: url as NSURL) }
        return image
    }

    func clear() {
        cache.removeAllObjects()
        responses.removeAllCachedResponses()
    }

    private func fetch(_ url: URL) async -> UIImage? {
        await copyCookies()
        let delegate = ImageRequestDelegate(server: baseURL, credential: basicAuth)
        guard let (data, response) = try? await session.data(for: URLRequest(url: url), delegate: delegate),
              let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
        return UIImage(data: data)
    }

    /// Brings the loader's cookie jar up to date with the page's, including cookies that are gone there.
    private func copyCookies() async {
        guard let cookies else { return }
        let current = await dataStore.httpCookieStore.allCookies()
        for old in cookies.cookies ?? [] where !current.contains(where: { $0.name == old.name && $0.domain == old.domain && $0.path == old.path }) {
            cookies.deleteCookie(old)
        }
        for cookie in current { cookies.setCookie(cookie) }
    }
}

/// Keeps an image request on its server: the password answers only that server's own challenge, and a
/// redirect elsewhere, such as to a sign-in page, isn't followed.
final class ImageRequestDelegate: NSObject, URLSessionTaskDelegate {
    private let server: URL
    private let credential: BasicAuthCredential?

    init(server: URL, credential: BasicAuthCredential?) {
        self.server = server
        self.credential = credential
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        let space = challenge.protectionSpace
        guard [NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest].contains(space.authenticationMethod) else {
            return (.performDefaultHandling, nil)
        }
        guard challenge.previousFailureCount == 0, let credential, credential.answers(space, of: server) else {
            return (.rejectProtectionSpace, nil)
        }
        return (.useCredential, URLCredential(user: credential.user, password: credential.password, persistence: .forSession))
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> URLRequest? {
        guard let url = request.url, ServerAddress.sameOrigin(url, server) else { return nil }
        return request
    }
}

/// An image from the connected server, with a placeholder in the active avatar shape while it loads.
/// When the URL changes, the old image stays until the new one has loaded, then cross-fades to it, so
/// an expression sprite changes the way SillyTavern's own does.
struct ServerImage<Placeholder: View>: View {
    let url: URL?
    let loader: ServerImageLoader?
    var contentMode: ContentMode = .fill
    @ViewBuilder var placeholder: () -> Placeholder
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .id(ObjectIdentifier(image))
                    .transition(.opacity)
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            guard let url, let loader else { image = nil; return }
            let next: UIImage?
            if let cached = loader.cachedImage(for: url) {
                next = cached
            } else {
                next = await loader.image(for: url)
            }
            // A newer URL may have replaced this one while it loaded.
            guard !Task.isCancelled, next !== image else { return }
            withAnimation(image == nil ? nil : .easeInOut(duration: 0.25)) { image = next }
        }
    }
}

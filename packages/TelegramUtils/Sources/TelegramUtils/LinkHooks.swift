import SwiftSignalKit
import TelegramCore

public struct LinkHooks {
    public let callbackLink: (String, @escaping (String) -> Void) -> Any
    public let openExternalLink: (String, Bool) -> Void
    public let markdownLink: (String) -> Any
    public let externalLink: (String, Bool) -> Any
    public let copiedLinkURL: (Any) -> String?

    public init(callbackLink: @escaping (String, @escaping (String) -> Void) -> Any, openExternalLink: @escaping (String, Bool) -> Void, markdownLink: @escaping (String) -> Any, externalLink: @escaping (String, Bool) -> Any, copiedLinkURL: @escaping (Any) -> String? = { _ in nil }) {
        self.callbackLink = callbackLink
        self.openExternalLink = openExternalLink
        self.markdownLink = markdownLink
        self.externalLink = externalLink
        self.copiedLinkURL = copiedLinkURL
    }

    private static var installed: LinkHooks?
    public static var shared: LinkHooks {
        guard let hooks = installed else { fatalError("LinkHooks.install must be called before links are used") }
        return hooks
    }
    public static func install(_ hooks: LinkHooks) { installed = hooks }
}

public func instantViewWebpage(account: Account, url: String) -> Signal<TelegramMediaWebpage?, NoError> {
    webpagePreview(account: account, urls: [url]) |> filter { $0 != .progress } |> mapToSignal { result in
        guard let webpage = result.result else { return .single(nil) }
        guard case let .Loaded(content) = webpage.content else { return .complete() }
        return .single(content.instantPage == nil ? nil : webpage)
    }
}

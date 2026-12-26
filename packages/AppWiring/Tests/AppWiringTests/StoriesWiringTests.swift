import AppWiring
import ChatCore
import FeatureNavigation
import Postbox
import TelegramContext
import XCTest
@testable import StoriesUI

final class StoriesWiringTests: WiringTestCase {
    func testEveryAppAnswersTheViewerPostingAndTheArchive() throws {
        AppHooks.install { nil }
        let hooks = StoriesHooks.shared
        XCTAssertNotNil(hooks.storyViewer)
        XCTAssertNotNil(hooks.storyViewers)
        XCTAssertNotNil(hooks.resolveStory)
        XCTAssertNotNil(hooks.storyPost)
        XCTAssertNotNil(hooks.storyEditor)
        XCTAssertNotNil(hooks.storyMedia)
        XCTAssertNotNil(hooks.restoreStoryCanvas)
        XCTAssertTrue(AppActions.isRegistered(.featureShowStories))
        XCTAssertTrue(AppActions.isRegistered(.featurePreloadStoryMedia))
        XCTAssertTrue(AppActions.isRegistered(.featureShowStoryCreator))
        XCTAssertTrue(AppActions.isRegistered(.featurePushArchivedStories))
    }

    func testTheEmojiRuleOfTheMacRunsInTheViewer() {
        XCTAssertEqual(StoriesHooks().fixUndefinedEmojies("\u{2665}", []).text, "\u{2665}")
        AppHooks.install { nil }
        XCTAssertEqual(StoriesHooks.shared.fixUndefinedEmojies("\u{2665}", []).text, "\u{2764}\u{fe0f}")
    }

    func testTheReplyFieldOfAStoryReportsItsText() throws {
        let context = try account()
        AppHooks.install { nil }
        let chat = ChatInteraction(chatLocation: .peer(PeerId(0)), context: context), query = ChatContextQuerySubscription()
        defer { query.cancel(); chat.endEmbeddedSession() }
        var texts: [String] = []
        let observing = chat.observeStoryInput(query) { value, _, _ in texts.append(value.effectiveInput.inputText) }
        defer { observing.dispose() }
        chat.update { $0.withUpdatedEffectiveInputState(.init(inputText: "Hello")) }
        waitUntil("the text of the field arrives") { texts.last == "Hello" }
    }
}

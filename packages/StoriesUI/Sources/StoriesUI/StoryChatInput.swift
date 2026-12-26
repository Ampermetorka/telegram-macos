import ChatCore
import ChatModeTypes
import SwiftSignalKit

extension ChatInteraction {
    func observeStoryInput(_ contextQuery: ChatContextQuerySubscription, changed: @escaping (ChatPresentationInterfaceState, _ queryChanged: Bool, _ animated: Bool) -> Void) -> Disposable {
        var previous = presentation
        let updates = presentationUpdates |> distinctUntilChanged(isEqual: { lhs, rhs in
            let lhs = lhs.value, rhs = rhs.value
            return lhs.effectiveInput == rhs.effectiveInput && lhs.isEmojiSection == rhs.isEmojiSection
                && lhs.inputQueryResult == rhs.inputQueryResult && lhs.state == rhs.state && lhs.slowMode == rhs.slowMode
        }) |> deliverOnMainQueue
        return updates.start(next: { [weak self] update in
            let value = update.value, old = previous
            previous = value
            guard let self, value != old else { return }
            if value.inputQueryResult != old.inputQueryResult || value.effectiveInput != old.effectiveInput || value.state != old.state {
                contextQuery.subscribe(contextQueryResultStateForChatInterfacePresentationState(value, context: context, currentQuery: contextQuery.current)) { [weak self] transform in
                    self?.update(animated: update.animated) { $0.updatedInputQueryResult(transform) }
                }
            }
            changed(value, value.inputQueryResult != old.inputQueryResult, update.animated)
        })
    }
}

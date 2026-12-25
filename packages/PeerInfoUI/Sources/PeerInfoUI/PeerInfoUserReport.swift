import LoomCore
import Postbox
import TelegramCore
import TelegramUtils

func peerInfoUserReportTarget(_ user: TelegramUser, accountPeerId: PeerId) -> PeerId? {
    let peer = EnginePeer(user)
    guard user.id.namespace == Namespaces.Peer.CloudUser, user.id != accountPeerId, !peer.isDeleted, user.botInfo == nil, !user.flags.contains(.isSupport), !peer.isService else {
        return nil
    }
    return user.id
}

func peerInfoReportReason(_ result: Value) -> ReportReasonValue? {
    let reasons: [String: ReportReason] = [
        "spam": .spam, "fake": .fake, "violence": .violence, "porno": .porno,
        "childAbuse": .childAbuse, "copyright": .copyright, "personalDetails": .personalDetails,
        "illegalDrugs": .illegalDrugs, "custom": .custom,
    ]
    guard let pair = result.asList, pair.count == 2, let reason = reasons[pair[0].text], let comment = pair[1].asString else { return nil }
    return ReportReasonValue(reason: reason, comment: comment)
}

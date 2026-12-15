import Foundation
import Testing
@testable import FNotchCore

private func announcement(_ json: String) -> Data { Data(json.utf8) }

private let maria = announcement("""
{"alias":"Maria's PC","version":"2.0","deviceModel":"Windows","deviceType":"desktop",\
"fingerprint":"abc123","port":53317,"protocol":"https","download":false,"announce":true}
""")

private func peer(_ alias: String, fingerprint: String) -> LocalSendPeer {
    let json = #"{"alias":"\#(alias)","fingerprint":"\#(fingerprint)"}"#
    return LocalSendPeer(announcement: announcement(json), from: "10.0.0.2")!
}

// MARK: Reading a device's announcement

@Test func anAnnouncementNamesTheDeviceAndWhereToReachIt() {
    let found = LocalSendPeer(announcement: maria, from: "192.168.1.20")
    #expect(found?.alias == "Maria's PC")
    #expect(found?.fingerprint == "abc123")
    #expect(found?.baseURL?.absoluteString == "https://192.168.1.20:53317")
}

@Test func aDeviceThatSaysNothingAboutItsPortAndProtocolIsReachedLikeTheDefault() {
    let found = peer("Phone", fingerprint: "f1")
    #expect(found.port == 53317)
    #expect(found.usesHTTPS)
}

@Test func aDeviceUsingHTTPIsReachedOverHTTP() {
    let json = announcement(#"{"alias":"Old","fingerprint":"f2","port":4000,"protocol":"http"}"#)
    #expect(LocalSendPeer(announcement: json, from: "10.0.0.9")?.baseURL?.absoluteString == "http://10.0.0.9:4000")
}

@Test func somethingThatIsNotAnAnnouncementIsIgnored() {
    #expect(LocalSendPeer(announcement: announcement("hello"), from: "10.0.0.2") == nil)
    #expect(LocalSendPeer(announcement: announcement(#"{"alias":"No fingerprint"}"#), from: "10.0.0.2") == nil)
    #expect(LocalSendPeer(announcement: announcement(#"{"alias":"","fingerprint":"x"}"#), from: "10.0.0.2") == nil)
}

// MARK: The devices found

@Test func devicesAreListedByName() {
    var peers = LocalSendPeers(ownFingerprint: "me")
    peers.found(peer("Tablet", fingerprint: "t"))
    peers.found(peer("laptop", fingerprint: "l"))
    peers.found(peer("Desktop", fingerprint: "d"))
    #expect(peers.all.map(\.alias) == ["Desktop", "laptop", "Tablet"])
}

@Test func aDeviceFoundAgainIsListedOnce() {
    var peers = LocalSendPeers(ownFingerprint: "me")
    peers.found(peer("Phone", fingerprint: "p"))
    peers.found(peer("Phone renamed", fingerprint: "p"))
    #expect(peers.all.map(\.alias) == ["Phone renamed"])
}

@Test func thisAppDoesNotListItself() {
    var peers = LocalSendPeers(ownFingerprint: "me")
    peers.found(peer("This Mac", fingerprint: "me"))
    #expect(peers.all.isEmpty)
}

@Test func clearingForgetsEveryDevice() {
    var peers = LocalSendPeers(ownFingerprint: "me")
    peers.found(peer("Phone", fingerprint: "p"))
    peers.clear()
    #expect(peers.all.isEmpty)
}

// MARK: What this app sends

private func object(_ data: Data) -> [String: Any] {
    (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
}

@Test func ourAnnouncementAsksDevicesToAnswerAndNamesAClosedPort() {
    let json = object(LocalSendDevice(alias: "Andre's Mac", fingerprint: "me").announcement())
    #expect(json["alias"] as? String == "Andre's Mac")
    #expect(json["fingerprint"] as? String == "me")
    #expect(json["announce"] as? Bool == true)
    #expect(json["port"] as? Int != LocalSendDevice.port)
}

@Test func theRequestListsEachFileByItsId() {
    let file = LocalSendFile(id: "f1", fileName: "photo.png", size: 2048, fileType: "image/png")
    let json = object(LocalSendDevice(alias: "Andre's Mac", fingerprint: "me").prepareUpload([file]))
    let info = json["info"] as? [String: Any]
    let files = json["files"] as? [String: [String: Any]]
    #expect(info?["alias"] as? String == "Andre's Mac")
    #expect(files?["f1"]?["fileName"] as? String == "photo.png")
    #expect(files?["f1"]?["size"] as? Int == 2048)
    #expect(files?["f1"]?["fileType"] as? String == "image/png")
}

@Test func theDevicesAnswerGivesATokenForEachFile() {
    let answer = announcement(#"{"sessionId":"s1","files":{"f1":"tok1"}}"#)
    let session = LocalSendSession(response: answer)
    let known = LocalSendFile(id: "f1", fileName: "a", size: 1, fileType: "text/plain")
    let unknown = LocalSendFile(id: "f2", fileName: "b", size: 1, fileType: "text/plain")
    #expect(session?.id == "s1")
    #expect(session?.token(for: known) == "tok1")
    #expect(session?.token(for: unknown) == nil)
    #expect(LocalSendSession(response: announcement("nope")) == nil)
}

// MARK: How a send ends

@Test func theDevicesStatusSaysWhetherItAccepted() {
    #expect(LocalSendFailure(prepareUploadStatus: 200) == nil)
    #expect(LocalSendFailure(prepareUploadStatus: 204) == nil)
    #expect(LocalSendFailure(prepareUploadStatus: 403) == .declined)
    #expect(LocalSendFailure(prepareUploadStatus: 409) == .busy)
    #expect(LocalSendFailure(prepareUploadStatus: 500) == .other)
}

@Test func theSectionNamesWhatIsGoingWhere() {
    #expect(LocalSendTransfer.idle.message == nil)
    #expect(LocalSendTransfer.sending(files: ["photo.png"], to: "Maria's PC").message == "Sending photo.png to Maria's PC…")
    #expect(LocalSendTransfer.sending(files: ["a", "b", "c"], to: "Maria's PC").message == "Sending 3 files to Maria's PC…")
    #expect(LocalSendTransfer.sent(files: ["photo.png"], to: "Maria's PC").message == "Sent photo.png to Maria's PC")
    #expect(LocalSendTransfer.failed(.declined, to: "Maria's PC").message == "Maria's PC declined the files")
}

@Test func onlyASendInProgressIsSending() {
    #expect(LocalSendTransfer.sending(files: ["a"], to: "x").isSending)
    #expect(!LocalSendTransfer.idle.isSending)
    #expect(!LocalSendTransfer.sent(files: ["a"], to: "x").isSending)
}

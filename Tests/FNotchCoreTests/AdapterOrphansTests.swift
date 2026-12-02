import Testing
@testable import FNotchCore

private let script = "/Apps/FNotch.app/Contents/Resources/mediaremote-adapter.pl"
private let stream = "/usr/bin/perl \(script) /Apps/FNotch.app/Contents/Frameworks/X.framework stream --micros"

@Test func anAdapterLeftWithLaunchdAsParentIsAnOrphan() {
    let list = "  501     1 \(stream)\n"
    #expect(AdapterOrphans.pids(inProcessList: list, runningScript: script) == [501])
}

@Test func anAdapterWithALiveParentIsNeverAnOrphan() {
    // A child started a moment ago by a running app has that app as parent.
    let list = "  502   400 \(stream)\n"
    #expect(AdapterOrphans.pids(inProcessList: list, runningScript: script).isEmpty)
}

@Test func otherProcessesAndShortLivedCommandsAreNotOrphans() {
    let list = """
      503     1 /usr/bin/perl /other/script.pl stream
      504     1 /usr/bin/perl \(script) /F.framework send 2
      505     1 /usr/sbin/cfprefsd
    """
    #expect(AdapterOrphans.pids(inProcessList: list, runningScript: script).isEmpty)
}

@Test func onlyTheOrphansAreListedWhenSeveralAdaptersRun() {
    let list = "  506     1 \(stream)\n  507   400 \(stream)\n  508     1 \(stream)\n"
    #expect(AdapterOrphans.pids(inProcessList: list, runningScript: script) == [506, 508])
}

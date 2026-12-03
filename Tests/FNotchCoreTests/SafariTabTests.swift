import Testing
@testable import FNotchCore

@Test func theArgumentsAreDashEScriptDashDashTitle() {
    let args = SafariTab.arguments(title: "Thirteen")
    #expect(args.count == 4)
    #expect(args[0] == "-e")
    #expect(args[1] == SafariTab.script)
    #expect(args[2] == "--")
    #expect(args[3] == "Thirteen")
}

@Test(arguments: [
    #"He said "hi""#,
    #"back\slash \"#,
    "line one\nline two",
    "-e",
    "--help",
    "it's",
    "",
])
func theTitleIsPassedVerbatim(title: String) {
    let args = SafariTab.arguments(title: title)
    #expect(args.last == title)
    #expect(args.count == 4)
}

@Test func theScriptIsTheSameForDifferentTitles() {
    let a = SafariTab.arguments(title: "Thirteen")
    let b = SafariTab.arguments(title: "\" & (do shell script \"x\") & \"")
    #expect(a[1] == b[1])
    #expect(!b[1].contains("do shell script \"x\""))
}

@Test func theScriptMatchesTheYouTubePrefixes() {
    let script = SafariTab.script
    for prefix in [
        "https://www.youtube.com/",
        "https://youtube.com/",
        "https://m.youtube.com/",
        "https://music.youtube.com/",
    ] {
        #expect(script.contains(prefix))
    }
}

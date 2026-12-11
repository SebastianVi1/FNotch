import Foundation
import Testing
@testable import FNotchCore

/// A throwaway defaults domain, so tests never touch the user's real defaults.
private func scratchDefaults() -> UserDefaults {
    let name = "FNotchTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

// MARK: Settings

@Test func clipboardNotesIsOffWhenNothingWasChosen() {
    #expect(Settings().clipboardNotes == false)
    #expect(Settings(loadingFrom: scratchDefaults()).clipboardNotes == false)
}

@Test func clipboardNotesChoiceRoundTripsAndLeavesOthersAlone() {
    for value in [true, false] {
        let defaults = scratchDefaults()
        var settings = Settings(loadingFrom: defaults)
        settings.clipboardNotes = value
        settings.save(to: defaults)
        let loaded = Settings(loadingFrom: defaults)
        #expect(loaded.clipboardNotes == value)
        #expect(loaded.pomodoro == false)
        #expect(loaded.calendar == false)
    }
}

// MARK: Notes

@Test func noNotesWhenNothingWasSaved() {
    #expect(ClipboardNotes(loadingFrom: scratchDefaults()).notes.isEmpty)
}

@Test func newestNoteGoesFirst() {
    var notes = ClipboardNotes()
    notes.add("first")
    notes.add("second")
    #expect(notes.notes == ["second", "first"])
}

@Test func blankTextIsNotSaved() {
    var notes = ClipboardNotes()
    #expect(notes.add("") == false)
    #expect(notes.add("  \n\t ") == false)
    #expect(notes.notes.isEmpty)
}

@Test func surroundingWhitespaceIsTrimmed() {
    var notes = ClipboardNotes()
    notes.add("  hello world\n")
    #expect(notes.notes == ["hello world"])
}

@Test func savingTheSameTextAgainMovesItToTheTop() {
    var notes = ClipboardNotes()
    notes.add("a")
    notes.add("b")
    notes.add("a")
    #expect(notes.notes == ["a", "b"])
}

@Test func oldestNotesAreDroppedPastTheLimit() {
    var notes = ClipboardNotes()
    for index in 0..<(ClipboardNotes.limit + 5) {
        notes.add("note \(index)")
    }
    #expect(notes.notes.count == ClipboardNotes.limit)
    #expect(notes.notes.first == "note \(ClipboardNotes.limit + 4)")
    #expect(notes.notes.last == "note 5")
}

@Test func aLongNoteIsCutToTheMaximumLength() {
    var notes = ClipboardNotes()
    notes.add(String(repeating: "x", count: ClipboardNotes.maxLength + 100))
    #expect(notes.notes.first?.count == ClipboardNotes.maxLength)
}

@Test func removingOneNoteKeepsTheOthersInOrder() {
    var notes = ClipboardNotes()
    notes.add("a")
    notes.add("b")
    notes.add("c")
    notes.remove("b")
    #expect(notes.notes == ["c", "a"])
    notes.remove("missing")
    #expect(notes.notes == ["c", "a"])
}

@Test func notesRoundTripThroughTheNextLaunch() {
    let defaults = scratchDefaults()
    var notes = ClipboardNotes()
    notes.add("kept")
    notes.add("also kept, with ünïcode and emoji 🧪")
    notes.save(to: defaults)
    #expect(ClipboardNotes(loadingFrom: defaults).notes == notes.notes)
}

@Test func anUnreadableSavedListMeansNoNotes() {
    let defaults = scratchDefaults()
    defaults.set(Data("not json".utf8), forKey: "clipboardNoteItems")
    #expect(ClipboardNotes(loadingFrom: defaults).notes.isEmpty)
}

@Test func aSavedListLongerThanTheLimitIsCut() {
    let defaults = scratchDefaults()
    let many = (0..<(ClipboardNotes.limit + 3)).map { "n\($0)" }
    defaults.set(try! JSONEncoder().encode(many), forKey: "clipboardNoteItems")
    #expect(ClipboardNotes(loadingFrom: defaults).notes == Array(many.prefix(ClipboardNotes.limit)))
}

// MARK: Widget

@Test func clipboardNotesColumnIsAddedAfterThePomodoro() {
    #expect(Widget.allCases.last == .clipboardNotes)
}

@Test func openSizeAddsTheClipboardColumn() {
    let size = PanelSize.small
    #expect(size.openSize(widgets: [.clipboardNotes]).width == size.size.width + size.clipboardWidth)
    #expect(size.openSize(widgets: [.clipboardNotes]).height == size.size.height)
}

@Test func clipboardWidthGrowsWithThePanel() {
    #expect(PanelSize.medium.clipboardWidth > PanelSize.small.clipboardWidth)
}

@Test func theWidgetStartsOffInTheBehavior() {
    #expect(PanelBehavior().clipboardNotesOn == false)
}

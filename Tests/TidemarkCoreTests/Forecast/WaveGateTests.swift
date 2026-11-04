import Testing
@testable import TidemarkCore

@Suite struct WaveGateSuite {
    @Test func theWavesDriftOnlyWhenNothingSaysStop() {
        var gate = WaveGate()
        #expect(!gate.runs)   // no window yet
        gate.windowVisible = true
        #expect(gate.runs)
        let reasons: [(String, (inout WaveGate) -> Void)] = [
            ("window hidden or covered", { $0.windowVisible = false }),
            ("screens asleep", { $0.screensAwake = false }),
            ("session resigned", { $0.sessionActive = false }),
            ("Reduce Motion", { $0.reduceMotion = true }),
            ("a picture", { $0.stillPicture = true }),
            ("an old reading", { $0.isOld = true }),
        ]
        for (name, stop) in reasons {
            var stopped = gate
            stop(&stopped)
            #expect(!stopped.runs, "\(name) should stop the waves")
        }
        // And back: every reverse puts them going again.
        var back = gate
        back.screensAwake = false; back.sessionActive = false; back.windowVisible = false
        back.screensAwake = true; back.sessionActive = true; back.windowVisible = true
        #expect(back.runs)
    }
}

/// The widget's window can have more than one reader at once (SwiftUI builds the new one before it removes the old one
/// when the bar switches from a message to the cards). One leaving must not hide the window from the others: on the
/// owner's Mac the old reader's exit left the water stopped for good while the new one still saw the window.
@Suite struct WindowReadersSuite {
    @Test func theWindowIsVisibleWhileAnyReaderSeesIt() {
        var readers = WindowReaders()
        #expect(!readers.anyVisible)
        readers.set(1, visible: false)
        #expect(!readers.anyVisible)
        readers.set(2, visible: true)
        #expect(readers.anyVisible)
    }

    @Test func aReaderLeavingDoesNotHideTheWindowFromTheOthers() {
        var readers = WindowReaders()
        readers.set(1, visible: true)   // the message's reader
        readers.set(2, visible: true)   // the cards' reader, built first
        readers.remove(1)               // then the message's reader leaves
        #expect(readers.anyVisible)
        readers.remove(2)
        #expect(!readers.anyVisible)
    }

    @Test func aReaderThatSeesItHiddenCountsAsHidden() {
        var readers = WindowReaders()
        readers.set(1, visible: true)
        readers.set(1, visible: false)
        #expect(!readers.anyVisible)
    }
}

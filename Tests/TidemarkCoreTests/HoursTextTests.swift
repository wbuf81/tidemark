import Testing
@testable import TidemarkCore

@Suite struct HoursTextTests {
    @Test func writesHoursAndMinutes() {
        #expect(HoursText.format(0) == "0h 00m")
        #expect(HoursText.format(5430) == "1h 30m")
        #expect(HoursText.format(5490) == "1h 32m")
        #expect(HoursText.format(32700) == "9h 05m")
        #expect(HoursText.format(69600) == "19h 20m")
    }

    @Test func shortDropsZeroMinutesAndHoursUnderAnHour() {
        #expect(HoursText.short(69600) == "19h 20m")
        #expect(HoursText.short(32700) == "9h 05m")
        #expect(HoursText.short(64800) == "18h")
        #expect(HoursText.short(2700) == "45m")
        #expect(HoursText.short(0) == "0m")
        #expect(HoursText.short(-5) == "0m")
    }

    @Test func partsSplitTheDigitsFromTheirUnits() {
        let a = HoursText.parts(69600)
        #expect(a.map(\.value) == ["19", "20"])
        #expect(a.map(\.unit) == ["h", "m"])
        let b = HoursText.parts(32700)
        #expect(b.map(\.value) == ["9", "05"])
        let c = HoursText.parts(64800)
        #expect(c.map(\.value) == ["18"] && c.map(\.unit) == ["h"])
        let d = HoursText.parts(2700)
        #expect(d.map(\.value) == ["45"] && d.map(\.unit) == ["m"])
        #expect(HoursText.parts(0).map(\.value) == ["0"])
    }

    @Test func spokenSaysItInWords() {
        #expect(HoursText.spoken(69600) == "19 hours 20 minutes")
        #expect(HoursText.spoken(3600) == "1 hour")
        #expect(HoursText.spoken(3660) == "1 hour 1 minute")
        #expect(HoursText.spoken(2700) == "45 minutes")
        #expect(HoursText.spoken(0) == "0 minutes")
    }
}

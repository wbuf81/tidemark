import Testing
@testable import TidemarkCore

@Suite struct WidgetMenuModelTests {
    private func entries(_ surface: WidgetMenuModel.Surface, signedIn: Bool = true, calendar: Bool = true, tide: TideStyle = .level,
                         showWeek: Bool = true, big: WidgetLimit = .fiveHours, water: WidgetLimit = .week) -> [WidgetMenuModel.Entry] {
        WidgetMenuModel.entries(signedIn: signedIn, calendar: calendar, tide: tide, showWeek: showWeek, surface: surface,
                                bigNumber: big, waterShows: water)
    }

    private func titles(_ list: [WidgetMenuModel.Entry]) -> [String] { list.map { $0.title ?? "—" } }

    private func checked(_ list: [WidgetMenuModel.Entry], _ title: String) -> [String] {
        (list.first { $0.title == title }?.children ?? []).filter(\.checked).compactMap(\.title)
    }

    @Test func theBarWithLimitsOnListsTheWaterCardChoices() {
        #expect(titles(entries(.bar(limitsOff: false), signedIn: false)) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Big number", "Water shows", "—", "Settings…", "Sign in…", "—", "Quit Tidemark"])
        #expect(titles(entries(.bar(limitsOff: false), calendar: false)) ==
                ["Refresh now", "Hide for 1 hour", "Big number", "Water shows", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func theBarWithLimitsOffListsTheWeekBandOnly() {
        #expect(titles(entries(.bar(limitsOff: true), signedIn: false)) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Show the week", "—", "Settings…", "Sign in…", "—", "Quit Tidemark"])
        // Without a week there is no band to show and none to open.
        #expect(titles(entries(.bar(limitsOff: true), calendar: false)) ==
                ["Refresh now", "Hide for 1 hour", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func theStripKeepsTideWithLimitsOnAndTheBarsWeekItemWithLimitsOff() {
        #expect(titles(entries(.strip(limitsOff: false))) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Tide", "—", "Settings…", "—", "Quit Tidemark"])
        #expect(titles(entries(.strip(limitsOff: true))) == titles(entries(.bar(limitsOff: true))))
    }

    @Test func theNotchKeepsTideAndHasNoWeekBandToToggle() {
        #expect(titles(entries(.notch)) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Tide", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func tideCheckFollowsTheSettingBothWays() {
        for style in TideStyle.allCases {
            #expect(checked(entries(.strip(limitsOff: false), tide: style), "Tide") == [style.label])
            #expect(checked(entries(.notch, tide: style), "Tide") == [style.label])
        }
        let commands = entries(.notch).first { $0.title == "Tide" }?.children.map(\.command)
        #expect(commands == TideStyle.allCases.map { .setTide($0) })
    }

    @Test func limitChoicesAreCheckedSubmenusSettingTheirLimit() {
        for big in WidgetLimit.allCases {
            for water in WidgetLimit.allCases {
                let list = entries(.bar(limitsOff: false), big: big, water: water)
                #expect(checked(list, "Big number") == [big.label] && checked(list, "Water shows") == [water.label])
                #expect(list.first { $0.title == "Big number" }?.children.map(\.command) == WidgetLimit.allCases.map { .setBigNumber($0) })
                #expect(list.first { $0.title == "Water shows" }?.children.map(\.command) == WidgetLimit.allCases.map { .setWaterShows($0) })
            }
        }
        let defaults = entries(.bar(limitsOff: false))
        #expect(checked(defaults, "Big number") == ["5 hours"] && checked(defaults, "Water shows") == ["Week"])
    }

    @Test func showTheWeekIsCheckedWhileTheBandShowsAndTogglesIt() {
        for shown in [true, false] {
            let item = entries(.bar(limitsOff: true), showWeek: shown).first { $0.title == "Show the week" }
            #expect(item?.checked == shown)
            #expect(item?.command == .setShowWeek(!shown))
        }
    }

    @Test func everySurfaceKeepsRefreshHideSettingsAndQuit() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .bar(limitsOff: true), .strip(limitsOff: false), .strip(limitsOff: true), .notch] {
            let list = titles(entries(surface, calendar: false))
            for title in ["Refresh now", "Hide for 1 hour", "Settings…", "Quit Tidemark"] { #expect(list.contains(title)) }
            #expect(!list.contains("Sign in…"))
            #expect(titles(entries(surface, signedIn: false, calendar: false)).contains("Sign in…"))
        }
    }
}

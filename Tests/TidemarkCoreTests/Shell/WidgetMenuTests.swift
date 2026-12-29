import Testing
@testable import TidemarkCore

@Suite struct WidgetMenuModelTests {
    private func entries(_ surface: WidgetMenuModel.Surface, signedIn: Bool = true, calendar: Bool = true,
                         showWeek: Bool = true, big: WidgetLimit = .fiveHours, water: WidgetLimit = .week, pace: PaceMark = .edges,
                         theme: WidgetTheme = .water, layout: CardLayout = .classic) -> [WidgetMenuModel.Entry] {
        WidgetMenuModel.entries(signedIn: signedIn, calendar: calendar, showWeek: showWeek, surface: surface,
                                bigNumber: big, waterShows: water, paceMark: pace, theme: theme, layout: layout)
    }

    private func titles(_ list: [WidgetMenuModel.Entry]) -> [String] { list.map { $0.title ?? "—" } }

    private func checked(_ list: [WidgetMenuModel.Entry], _ title: String) -> [String] {
        (list.first { $0.title == title }?.children ?? []).filter(\.checked).compactMap(\.title)
    }

    @Test func theBarWithLimitsOnListsTheWaterCardChoices() {
        #expect(titles(entries(.bar(limitsOff: false), signedIn: false)) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Theme", "Card", "Big number", "Water shows", "Pace mark", "—", "Settings…", "Sign in…", "—", "Quit Tidemark"])
        #expect(titles(entries(.bar(limitsOff: false), calendar: false)) ==
                ["Refresh now", "Hide for 1 hour", "Theme", "Card", "Big number", "Water shows", "Pace mark", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func theBarWithLimitsOffListsTheWeekBandOnly() {
        #expect(titles(entries(.bar(limitsOff: true), signedIn: false)) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Theme", "Show the week", "—", "Settings…", "Sign in…", "—", "Quit Tidemark"])
        // Without a week there is no band to show and none to open.
        #expect(titles(entries(.bar(limitsOff: true), calendar: false)) ==
                ["Refresh now", "Hide for 1 hour", "Theme", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func theStripWithLimitsOnListsTheBarsChoicesAndWithLimitsOffTheBarsWeekItem() {
        #expect(titles(entries(.strip(limitsOff: false))) == titles(entries(.bar(limitsOff: false))))
        #expect(titles(entries(.strip(limitsOff: true))) == titles(entries(.bar(limitsOff: true))))
    }

    @Test func theNotchListsTheWaterCardChoicesAndHasNoWeekBandToToggle() {
        #expect(titles(entries(.notch(limitsOff: false))) ==
                ["Refresh now", "Hide for 1 hour", "Open week calendar", "Theme", "Card", "Big number", "Water shows", "Pace mark", "—", "Settings…", "—", "Quit Tidemark"])
    }

    @Test func noMenuOffersTideAnyMore() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .bar(limitsOff: true), .strip(limitsOff: false), .strip(limitsOff: true), .notch(limitsOff: false), .notch(limitsOff: true)] {
            #expect(!titles(entries(surface)).contains("Tide"))
        }
    }

    @Test func limitChoicesAreCheckedSubmenusSettingTheirLimit() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .strip(limitsOff: false), .notch(limitsOff: false)] {
            for big in WidgetLimit.allCases {
                for water in WidgetLimit.allCases {
                    let list = entries(surface, big: big, water: water)
                    #expect(checked(list, "Big number") == [big.label] && checked(list, "Water shows") == [water.label])
                    #expect(list.first { $0.title == "Big number" }?.children.map(\.command) == WidgetLimit.allCases.map { .setBigNumber($0) })
                    #expect(list.first { $0.title == "Water shows" }?.children.map(\.command) == WidgetLimit.allCases.map { .setWaterShows($0) })
                }
            }
        }
        let defaults = entries(.bar(limitsOff: false))
        #expect(checked(defaults, "Big number") == ["5 hours"] && checked(defaults, "Water shows") == ["Week"])
    }

    @Test func paceMarkIsACheckedSubmenuOnTheWaterCardSurfaces() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .strip(limitsOff: false), .notch(limitsOff: false)] {
            for pace in PaceMark.allCases {
                let list = entries(surface, pace: pace)
                #expect(checked(list, "Pace mark") == [pace.label])
                #expect(list.first { $0.title == "Pace mark" }?.children.map(\.command) == PaceMark.allCases.map { .setPaceMark($0) })
                #expect(titles(list).firstIndex(of: "Pace mark") == titles(list).firstIndex(of: "Water shows").map { $0 + 1 })
            }
            #expect(checked(entries(surface), "Pace mark") == ["Edges"])
        }
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: true), .strip(limitsOff: true), .notch(limitsOff: true)] {
            #expect(!titles(entries(surface)).contains("Pace mark"))
        }
    }

    @Test func themeIsACheckedSubmenuEverywhere() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .bar(limitsOff: true), .strip(limitsOff: false), .strip(limitsOff: true), .notch(limitsOff: false), .notch(limitsOff: true)] {
            for theme in WidgetTheme.allCases {
                let list = entries(surface, theme: theme)
                #expect(checked(list, "Theme") == [theme.label])
                #expect(list.first { $0.title == "Theme" }?.children.map(\.command) == WidgetTheme.allCases.map { .setTheme($0) })
            }
        }
    }

    @Test func weekFirstHidesTheChoicesItDecides() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .strip(limitsOff: false), .notch(limitsOff: false)] {
            let list = entries(surface, layout: .weekFirst)
            #expect(checked(list, "Card") == ["Week first"])
            #expect(!titles(list).contains("Big number") && !titles(list).contains("Water shows"))
            #expect(titles(list).contains("Pace mark"))
        }
        #expect(!titles(entries(.bar(limitsOff: true))).contains("Card"))
    }

    @Test func aSceneSaysLevelInsteadOfWater() {
        #expect(titles(entries(.notch(limitsOff: false), theme: .tokyo)).contains("Level shows"))
        #expect(!titles(entries(.notch(limitsOff: false), theme: .tokyo)).contains("Water shows"))
    }

    @Test func showTheWeekIsCheckedWhileTheBandShowsAndTogglesIt() {
        for shown in [true, false] {
            let item = entries(.bar(limitsOff: true), showWeek: shown).first { $0.title == "Show the week" }
            #expect(item?.checked == shown)
            #expect(item?.command == .setShowWeek(!shown))
        }
    }

    @Test func everySurfaceKeepsRefreshHideSettingsAndQuit() {
        for surface in [WidgetMenuModel.Surface.bar(limitsOff: false), .bar(limitsOff: true), .strip(limitsOff: false), .strip(limitsOff: true), .notch(limitsOff: false), .notch(limitsOff: true)] {
            let list = titles(entries(surface, calendar: false))
            for title in ["Refresh now", "Hide for 1 hour", "Settings…", "Quit Tidemark"] { #expect(list.contains(title)) }
            #expect(!list.contains("Sign in…"))
            #expect(titles(entries(surface, signedIn: false, calendar: false)).contains("Sign in…"))
        }
    }
}

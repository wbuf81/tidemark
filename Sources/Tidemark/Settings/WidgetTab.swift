import SwiftUI
import TidemarkCore

/// Widget: where the widget or the notch sits and how big it is, the water cards' choices, and the bubbles.
struct WidgetTab: View {
    @ObservedObject var hub: SettingsHub
    @ObservedObject var settings: Settings
    @ObservedObject var model: AppModel

    init(hub: SettingsHub) {
        self.hub = hub
        settings = hub.settings
        model = hub.model
    }

    static let notchShapes: [(NotchLook, String)] = [(.hardware, "Hardware notch"), (.island, "Floating island")]
    static let notchPlaces: [(NotchPlace, String)] = [(.topRight, "Top right"), (.bottomRight, "Bottom right")]
    static let notchSizes: [(NotchOpenSize, String)] = [(.m, "Medium"), (.l, "Large")]
    static let layouts: [(LayoutChoice, String)] = [(.automatic, "Automatic (vertical on the sides)"),
                                                    (.horizontal, "Horizontal"), (.vertical, "Vertical")]
    /// Position's extra choice while the widget sits where it was dragged, between the snap points.
    static let draggedSpot = "Where you dragged it"

    var body: some View {
        Form {
            Section("Look") {
                VStack(alignment: .leading, spacing: 4) {
                    Picker("Theme", selection: $settings.widgetTheme) {
                        ForEach(WidgetTheme.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    Caption("Every card is drawn in it. Or right-click the \(place)")
                }
                if !model.limitsOff {
                    VStack(alignment: .leading, spacing: 4) {
                        Picker("Card", selection: $settings.cardLayout) {
                            ForEach(CardLayout.allCases, id: \.self) { Text($0.label).tag($0) }
                        }
                        Caption("Week first: the week big, whether it will last, and which plan to use")
                    }
                }
            }
            Section("Display") {
                if settings.displayMode == .notch { notch } else { widget }
                skyChoices
            }
            Section("In use") {
                Toggle(settings.widgetTheme.isScene ? "Livelier while Claude Code works" : "Bubbles while Claude Code works", isOn: $settings.bubblesWhileWorking)
            }
        }
        .formStyle(.grouped)
    }

    private var place: String { settings.displayMode == .notch ? "notch" : "widget" }

    @ViewBuilder private var notch: some View {
        Picker("Shape", selection: $settings.notchLook) {
            ForEach(Self.notchShapes, id: \.0) { Text($0.1).tag($0.0) }
        }
        Picker("Place", selection: $settings.notchPlace) {
            ForEach(Self.notchPlaces, id: \.0) { Text($0.1).tag($0.0) }
        }
        LabeledContent("Width") {
            PointSlider(title: "Width", value: shownNotchWidth, range: notchRange) { settings.notchWidth = $0 }
        }
        Picker("Opens to", selection: $settings.notchOpensTo) {
            ForEach(Self.notchSizes, id: \.0) { Text($0.1).tag($0.0) }
        }
        Toggle("Status rim", isOn: $settings.notchRim)
        if model.limitsOff { showWeekToggle } else { limitChoices }
        textSizePicker
    }

    @ViewBuilder private var widget: some View {
        Picker("Position", selection: positionBinding) {
            if case .free? = settings.widgetSpot { Text(Self.draggedSpot).tag(SnapPoint?.none) }
            ForEach(SnapPoint.allCases, id: \.self) { Text(WidgetView.title($0)).tag(Optional($0)) }
        }
        Picker("Layout", selection: Binding(get: { settings.layoutChoice }, set: hub.setLayout)) {
            ForEach(Self.layouts, id: \.0) { Text($0.1).tag($0.0) }
        }
        LabeledContent("Width") {
            VStack(alignment: .trailing, spacing: 2) {
                PointSlider(title: "Width", value: shownWidth, range: widthRange, set: hub.setWidth)
                if let fitted = fittedWidth { Caption("Fitted to \(Int(fitted)) pt beside the Dock") }
            }
        }
        if model.limitsOff {
            // Plan limits off: Claude Code's status card and the week card.
            showWeekToggle
        } else {
            limitChoices
        }
        textSizePicker
        // Fitting and measuring only apply to the horizontal widget.
        if !model.vertical {
            Toggle("Fit beside the Dock", isOn: $settings.fitBesideDock)
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Measure the Dock exactly", isOn: Binding(get: { settings.measureDock }, set: hub.setMeasureDock))
                if !settings.measureDock { Caption("Asks for Accessibility; reads only the Dock’s size") }
                if settings.measureDock {
                    if hub.dockAccessAllowed {
                        Caption("Reads only the Dock's size, so minimized windows count.")
                    } else {
                        HStack {
                            Caption("Needs Accessibility permission.")
                            Spacer()
                            Button("Allow in System Settings…", action: hub.askDockAccess)
                        }
                    }
                }
            }
        }
    }

    /// The sky and the gentle motion, on every water card (the bar, the strip, the notch and the details card) and the main window.
    @ViewBuilder private var skyChoices: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Sky follows the time of day", isOn: $settings.skyFollowsTime)
            Caption(settings.widgetTheme.isScene ? "Dawn, day, sunset or night over the main window; behind the cards only with the Water theme"
                : "Dawn, day, sunset or night behind the water, and over the main window, with the sun or moon")
        }
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Gentle motion when idle", isOn: $settings.idleMotion)
            Caption(settings.widgetTheme.isScene ? "The scene drifts slowly; working is livelier. Reduce Motion stills it"
                : "Slow waves, a twinkle and a glint; working is livelier. Reduce Motion stills it")
        }
    }

    private var showWeekToggle: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Show the week", isOn: $settings.showWeekBand)
            Caption("Or right-click the \(place)")
        }
    }

    /// The water cards' two choices, on the bar, the strip and the notch alike.
    @ViewBuilder private var limitChoices: some View {
        if settings.cardLayout == .classic {
            VStack(alignment: .leading, spacing: 4) {
                Picker("Big number", selection: $settings.bigNumber) {
                    ForEach(WidgetLimit.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Caption("The other limit sits small beside it. Or right-click the \(place)")
            }
            VStack(alignment: .leading, spacing: 4) {
                Picker(settings.widgetTheme.levelTitle, selection: $settings.waterShows) {
                    ForEach(WidgetLimit.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Caption("Or right-click the \(place)")
            }
        }
        VStack(alignment: .leading, spacing: 4) {
            Picker("Pace mark", selection: $settings.paceMark) {
                ForEach(PaceMark.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            Caption("Where the \(settings.widgetTheme.isScene ? "level" : "water") would stand now at an even pace. Or right-click the \(place)")
        }
    }

    private var textSizePicker: some View {
        Picker("Text size", selection: Binding(
            get: { WidgetView.sizes.min { abs($0.1 - settings.sizeScale) < abs($1.1 - settings.sizeScale) }?.1 ?? 1 },
            set: hub.setSize)) {
            ForEach(WidgetView.sizes, id: \.1) { Text($0.0).tag($0.1) }
        }
    }

    /// The snap point the widget sits at (the bottom right until it has been moved), or nil when it
    /// was dragged somewhere between the points.
    private var positionBinding: Binding<SnapPoint?> {
        Binding(
            get: {
                switch settings.widgetSpot {
                case nil: SnapPoint.bottomRight
                case .snapped(let point)?: point
                case .free?: nil
                }
            },
            set: { if let point = $0 { hub.place(point) } })
    }

    private var widthRange: ClosedRange<Double> {
        model.vertical ? WidgetSizing.stripMin...WidgetSizing.stripMax
            : WidgetSizing.widthRange(orgs: model.orgs.count)
    }

    private var notchRange: ClosedRange<Double> { NotchSizing.restRange(orgs: model.orgs.count) }

    private var shownNotchWidth: Double {
        min(max(settings.notchWidth, notchRange.lowerBound), notchRange.upperBound)
    }

    private var shownWidth: Double {
        min(max(model.vertical ? settings.stripWidth : settings.widgetWidth, widthRange.lowerBound), widthRange.upperBound)
    }

    /// The width the horizontal widget is drawn at when that's narrower than the saved one.
    private var fittedWidth: Double? {
        let drawn = Double(model.widgetLayoutWidth)
        return !model.vertical && drawn < shownWidth - 0.5 ? drawn : nil
    }
}

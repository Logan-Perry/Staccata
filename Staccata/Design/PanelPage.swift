//
//  PanelPage.swift
//  Staccata
//

import SwiftUI

/// Where a panel can stop. Everything is measured from the top of the screen.
nonisolated struct PanelLayout: Equatable {
    enum Place: Equatable { case up, half, down }

    /// Where the top of the panel is in each place.
    let up: CGFloat
    let half: CGFloat
    let down: CGFloat
    /// The empty space above the panel in the scroll view, which is also how far it can go down.
    let travel: CGFloat

    /// The screen that the design is measured on.
    static let designHeight: CGFloat = 874

    /// - Parameters:
    ///   - half: The half open place on the design's screen.
    ///   - headerHeight: With large text the header is higher, so the panel stays further up to show all of it.
    init(height: CGFloat, safeTop: CGFloat, half: CGFloat, headerHeight: CGFloat) {
        up = safeTop + 50
        travel = height - 126
        let lowest = max(up, min(travel, height - headerHeight - 26))
        self.half = min(lowest, max(up, half * height / Self.designHeight))
        // Two stops close together would feel like a hitch, so a very high header leaves only one of them.
        down = lowest - self.half < 80 ? self.half : lowest
    }

    /// A panel that stays where it is. Its content only scrolls when it does not fit.
    init(fixedAt top: CGFloat) {
        up = top
        half = top
        down = top
        travel = top
    }

    /// How far the page is scrolled in each place.
    func offset(_ place: Place) -> CGFloat {
        switch place {
        case .up: travel - up
        case .half: travel - half
        case .down: travel - down
        }
    }

    func place(at offset: CGFloat) -> Place {
        [Place.down, .half, .up].min { abs(self.offset($0) - offset) < abs(self.offset($1) - offset) } ?? .half
    }

    /// How far, in seconds, the speed of the finger carries the panel. The system's own momentum is much longer
    /// and runs past a stop with a light swipe.
    private static let momentum: CGFloat = 0.08
    /// A swipe faster than this, in points per second, goes to the next stop.
    private static let flickSpeed: CGFloat = 1100
    /// Shorter touches are never a flick.
    private static let flickDistance: CGFloat = 24
    /// Leaving the top takes less than the other moves.
    private static let leaveDistance: CGFloat = 60
    private static let leaveSpeed: CGFloat = 400

    /// Where a scroll ends when the finger lifts.
    /// - Parameters:
    ///   - proposed: Where the system would come to rest.
    ///   - current: Where the finger lifts.
    ///   - start: Where the finger came down.
    ///   - speed: In points per second, positive on the way up.
    func stop(proposed: CGFloat, current: CGFloat, start: CGFloat, speed: CGFloat) -> CGFloat {
        let up = offset(.up), half = offset(.half)
        // Past the last stop the content scrolls freely, and a flick back ends at its top.
        if current >= up { return max(proposed, up) }
        if start >= up - 1, current > half {
            let isPulled = up - current >= Self.leaveDistance && speed < Self.flickSpeed
            // A scroll back through the content that ends just past its top is not meant for the panel.
            let isFlicked = start <= up + 1 && speed < -Self.leaveSpeed
            return isPulled || isFlicked ? half : up
        }
        // Below it the panel itself moves, and never runs on into its content.
        let stops = down == self.half ? [half, up] : [offset(.down), half, up]
        func nearest(_ y: CGFloat) -> Int { stops.indices.min { abs(stops[$0] - y) < abs(stops[$1] - y) } ?? 0 }
        let from = nearest(start), here = nearest(current)
        var target = nearest(current + speed * Self.momentum)
        if target == from, abs(speed) > Self.flickSpeed, abs(current - start) >= Self.flickDistance {
            target += speed > 0 ? 1 : -1
        }
        // One stop at a time, unless the finger itself went further.
        return stops[min(max(target, min(from - 1, here), 0), max(from + 1, here), stops.count - 1)]
    }

    /// 0 when half open, 1 when the panel is all the way up.
    func raised(at offset: CGFloat) -> CGFloat {
        fraction(offset - self.offset(.half), of: self.offset(.up) - self.offset(.half))
    }

    /// 0 when half open, 1 when the panel is all the way down.
    func lowered(at offset: CGFloat) -> CGFloat {
        fraction(self.offset(.half) - offset, of: self.offset(.half) - self.offset(.down))
    }

    private func fraction(_ part: CGFloat, of whole: CGFloat) -> CGFloat {
        whole > 0 ? min(1, max(0, part / whole)) : 0
    }
}

/// How far the page has scrolled. Only the scene and the grabber read it, because it changes on every frame.
@Observable
private final class PanelScroll {
    var y: CGFloat
    /// Where a tap sends the panel. The system asks for a stop then too, not only when a finger lifts.
    @ObservationIgnored var goal: CGFloat?
    /// Whether the panel has been moved. Until then it stays half open: while a page comes in, its size changes
    /// a few times, and the system asks for a new stop each time, sometimes from a place that is not real.
    @ObservationIgnored var hasMoved = false
    /// Where the finger came down. `nil` once the panel is on its own.
    @ObservationIgnored var start: CGFloat?
    /// The stop the panel slides to by itself once the finger is gone.
    @ObservationIgnored var landing: Landing?

    struct Landing {
        let y: CGFloat
        let speed: CGFloat
    }

    init(y: CGFloat) { self.y = y }
}

private struct Settling: Equatable {
    let isOff: Bool
    let contentHeight: CGFloat
}

private struct PanelStops: ScrollTargetBehavior {
    let layout: PanelLayout
    let scroll: PanelScroll

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        guard scroll.hasMoved else {
            target.rect.origin.y = layout.offset(.half)
            return
        }
        // The system gives points per millisecond.
        let speed = context.velocity.dy * 1000
        let stop = scroll.goal ?? layout.stop(
            proposed: target.rect.minY, current: scroll.y, start: scroll.start ?? scroll.y, speed: speed
        )
        if scroll.goal == nil, scroll.start != nil, scroll.y < layout.offset(.up) {
            // The system is slow to come to rest, and jumps when the stop is behind the finger. So it stops here,
            // and the panel does the rest.
            scroll.landing = PanelScroll.Landing(y: stop, speed: speed)
            target.rect.origin.y = scroll.y
        } else {
            scroll.landing = nil
            target.rect.origin.y = stop
        }
    }
}

/// The texts at the top of a panel: a big title with an optional number on the same line.
struct PanelTitle {
    let title: String
    let subtitle: String
    var value: String?
    var valueDetail: String?
    /// What VoiceOver says for the number.
    var spokenValue: String?
    var style = Style.name

    enum Style {
        /// The name of a race or a person, on one line.
        case name
        /// A headline, as long as it needs to be.
        case headline
        /// A sentence that is the title of the page.
        case page
    }
}

/// A page with a scene and a panel that can be pulled up over it.
///
/// It is one normal scroll view, so the system does all of the movement. The scene shows through the empty
/// space at the top, and the panel is a section with a header that stays in place.
struct PanelPage<Scene: View, Buttons: View, Content: View>: View {
    let title: PanelTitle
    /// Where the panel starts, on a screen that is 874 high.
    let half: CGFloat
    /// Off for a panel that cannot be moved. That one has no grabber either.
    var isMovable = true
    /// The scene keeps this much space at the top for the buttons and the mountains.
    var sceneTop: CGFloat = 190
    var showsClose = true
    @ViewBuilder let scene: Scene
    @ViewBuilder let buttons: Buttons
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GeometryReader { proxy in
            PanelBody(
                title: title, half: half, isMovable: isMovable, sceneTop: sceneTop,
                height: proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom,
                width: proxy.size.width,
                // The navigation bar is part of the safe area, but the panel starts beside it.
                safeTop: proxy.safeAreaInsets.top - PageHeader.barHeight,
                scene: scene, content: content
            )
            .ignoresSafeArea()
        }
        .navigationTitle(title.title)
        .navigationBarTitleDisplayMode(.inline)
        // The title is on the panel already.
        .toolbar(removing: .title)
        .navigationBarBackButtonHidden()
        .toolbar {
            if showsClose {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").fontWeight(.semibold).foregroundStyle(Color(.ink))
                    }
                    .accessibilityLabel("Close")
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) { buttons }
        }
        .background { SwipeBack().frame(width: 0, height: 0).accessibilityHidden(true) }
    }
}

private struct PanelBody<Scene: View, Content: View>: View {
    let title: PanelTitle
    let half: CGFloat
    let isMovable: Bool
    let sceneTop: CGFloat
    let height: CGFloat
    let width: CGFloat
    let safeTop: CGFloat
    let scene: Scene
    let content: Content

    @State private var scroll: PanelScroll
    @State private var position: ScrollPosition
    @State private var headerHeight: CGFloat = 100
    @State private var nudges = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        title: PanelTitle, half: CGFloat, isMovable: Bool, sceneTop: CGFloat,
        height: CGFloat, width: CGFloat, safeTop: CGFloat, scene: Scene, content: Content
    ) {
        self.title = title
        self.half = half
        self.isMovable = isMovable
        self.sceneTop = sceneTop
        self.height = height
        self.width = width
        self.safeTop = safeTop
        self.scene = scene
        self.content = content
        let layout = isMovable
            ? PanelLayout(height: height, safeTop: safeTop, half: half, headerHeight: 100)
            : Self.fixed(half, height)
        _scroll = State(initialValue: PanelScroll(y: layout.offset(.half)))
        _position = State(initialValue: ScrollPosition(y: layout.offset(.half)))
    }

    private var layout: PanelLayout {
        isMovable
            ? PanelLayout(height: height, safeTop: safeTop, half: half, headerHeight: headerHeight)
            : Self.fixed(fixedTop, height)
    }

    /// With large text the panel needs more of the screen.
    private var fixedTop: CGFloat { typeSize.isAccessibilitySize ? 220 : half }

    private static func fixed(_ top: CGFloat, _ height: CGFloat) -> PanelLayout {
        PanelLayout(fixedAt: top * height / PanelLayout.designHeight)
    }

    var body: some View {
        let layout = layout
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                Color.clear.frame(height: layout.travel - layout.up).accessibilityHidden(true)
                Section {
                    content
                        .frame(maxWidth: 500)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 40)
                        // Always long enough for the panel to go all the way up.
                        .frame(minHeight: max(0, height - layout.up - headerHeight), alignment: .top)
                        .background(alignment: .top) {
                            // Runs on below the end, for when the page is pulled past it.
                            Color(.panel).padding(.bottom, -height)
                        }
                        .mask { BelowHeader(top: headerHeight).padding(.bottom, -height) }
                } header: {
                    PanelHeader(title: title, layout: layout, scroll: scroll, move: isMovable ? move : nil)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
                }
            }
            // Lazy stacks only guess their height at first, and a page that seems short cannot start half open.
            .frame(minHeight: layout.travel - layout.up + height - layout.up, alignment: .top)
        }
        .contentMargins(.top, layout.up, for: .scrollContent)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(isMovable ? .automatic : .basedOnSize)
        .scrollPosition($position)
        .scrollTargetBehavior(PanelStops(layout: layout, scroll: scroll))
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, y in
            scroll.y = y
        }
        .onScrollGeometryChange(for: Settling.self) { geometry in
            let y = geometry.contentOffset.y + geometry.contentInsets.top
            return Settling(isOff: abs(y - layout.offset(.half)) > 1, contentHeight: geometry.contentSize.height)
        } action: { _, new in
            guard new.isOff, !scroll.hasMoved else { return }
            nudges += 1
            // A little different every time, because setting the same position again does nothing.
            position.scrollTo(y: layout.offset(.half) + (nudges.isMultiple(of: 2) ? 0 : 0.1))
        }
        .onScrollPhaseChange { old, phase in
            if phase == .interacting || old == .animating { scroll.goal = nil }
            if phase == .interacting || phase == .animating { scroll.hasMoved = true }
            if phase == .interacting {
                scroll.start = scroll.y
                scroll.landing = nil
            } else {
                scroll.start = nil
                land()
            }
        }
        .scrollEdgeEffectHidden(true, for: .all)
        .background { SceneBackdrop(layout: layout, scroll: scroll, width: width, top: sceneTop, scene: scene) }
    }

    /// Slides to the stop with the speed the finger had.
    private func land() {
        guard let landing = scroll.landing else { return }
        scroll.landing = nil
        let distance = landing.y - scroll.y
        guard abs(distance) > 0.5 else { return }
        scroll.goal = landing.y
        let speed = min(max(landing.speed / distance, -12), 12)
        withAnimation(.interpolatingSpring(duration: 0.35, bounce: 0.15, initialVelocity: speed)) {
            position.scrollTo(y: landing.y)
        }
    }

    private func move(to place: PanelLayout.Place) {
        scroll.goal = layout.offset(place)
        scroll.hasMoved = true
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : Theme.spring) {
            position.scrollTo(y: layout.offset(place))
        }
    }
}

/// Shows only what is below the header, with a soft edge. Without it the content would come out above the
/// panel, because the header has round corners and there is nothing but the scene behind it.
private struct BelowHeader: View {
    /// Measured from where the header stays in place, like the scroll view's own space.
    let top: CGFloat
    private static let fade: CGFloat = 14

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: Self.fade)
            Color.black
        }
        // At rest the soft edge is behind the header.
        .padding(.top, -Self.fade)
        .visualEffect { [top] content, proxy in
            content.offset(y: max(0, top - proxy.frame(in: .scrollView).minY))
        }
    }
}

// MARK: - Header

private struct PanelHeader: View {
    let title: PanelTitle
    let layout: PanelLayout
    let scroll: PanelScroll
    /// `nil` for a panel that stays where it is.
    let move: ((PanelLayout.Place) -> Void)?
    @Environment(\.colorScheme) private var colorScheme

    private static let shape = UnevenRoundedRectangle(topLeadingRadius: 38, topTrailingRadius: 38, style: .continuous)

    var body: some View {
        VStack(spacing: 0) {
            if let move { Grabber(layout: layout, scroll: scroll, move: move) }
            PanelTitleView(title: title)
                .padding(.top, 6)
                .padding(.horizontal, Theme.textMargin)
                .frame(maxWidth: 500)
        }
        .padding(.top, 6)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background {
            Self.shape
                .fill(Color(.panel))
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.18), radius: 28, y: -2)
                // Only above the panel, never on its content.
                .mask { Rectangle().padding(.top, -90) }
        }
        .contentShape(Self.shape)
        .onTapGesture { move?(layout.place(at: scroll.y) == .up ? .half : .up) }
    }
}

private struct Grabber: View {
    let layout: PanelLayout
    let scroll: PanelScroll
    let move: (PanelLayout.Place) -> Void

    var body: some View {
        let place = layout.place(at: scroll.y)
        Capsule()
            .fill(Color(.inkTertiary).opacity(0.6))
            .frame(width: 36, height: 5)
            .accessibilityElement()
            .accessibilityLabel("Panel")
            .accessibilityValue(place == .up ? "Up" : place == .half ? "Half open" : "Down")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: move(place == .down ? .half : .up)
                case .decrement: move(place == .up ? .half : .down)
                @unknown default: break
                }
            }
    }
}

/// A big title with a number at its right, on a panel and on the race cards of Today.
struct PanelTitleView: View {
    let title: PanelTitle
    private let valueFont: Font
    @ScaledMetric private var size: CGFloat
    @Environment(\.dynamicTypeSize) private var typeSize

    init(title: PanelTitle, size: CGFloat = 44, valueFont: Font = .title.bold()) {
        self.title = title
        self.valueFont = valueFont
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    name
                    subtitle
                    HStack(alignment: .firstTextBaseline, spacing: 10) { value; detail }.minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        name
                        Spacer(minLength: 0)
                        value.layoutPriority(1)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        subtitle
                        Spacer(minLength: 0)
                        detail.layoutPriority(1)
                    }
                }
            }
        }
    }

    private var name: some View {
        Group {
            switch title.style {
            case .name:
                Text(title.title)
                    .font(.system(size: size, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
            case .headline:
                Balanced { Text(title.title).font(.title.bold()) }.padding(.top, 8)
            case .page:
                Text(title.title).font(.largeTitle.bold()).padding(.top, 8)
            }
        }
        .foregroundStyle(Color(.ink))
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var subtitle: some View {
        if !title.subtitle.isEmpty {
            Text(title.subtitle)
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
                // Two lines before it gets cut off.
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var value: some View {
        if let value = title.value {
            Text(value)
                .font(valueFont)
                .monospacedDigit()
                .foregroundStyle(Color(.ink))
                .lineLimit(1)
                .accessibilityLabel(title.spokenValue ?? [value, title.valueDetail].compactMap(\.self).joined(separator: " "))
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let detail = title.valueDetail {
            Text(detail)
                .font(.body)
                .monospacedDigit()
                .foregroundStyle(Color(.inkSecondary))
                .lineLimit(1)
                // Part of what VoiceOver says for the number.
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Scene

/// The mountains with the scene in front. Moves up and grows a little with the panel.
private struct SceneBackdrop<Scene: View>: View {
    let layout: PanelLayout
    let scroll: PanelScroll
    let width: CGFloat
    let top: CGFloat
    let scene: Scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let raised = reduceMotion ? 0 : layout.raised(at: scroll.y)
        let lowered = reduceMotion ? 0 : layout.lowered(at: scroll.y)
        ZStack(alignment: .top) {
            Color(.sceneFloor)
            Color(.appBackground).frame(height: 190)
            Image("scene-mountains")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: width)
                .accessibilityHidden(true)
            scene
                .frame(width: width, height: max(0, layout.half - top))
                .padding(.top, top)
        }
        .scaleEffect(1 + 0.07 * raised + 0.10 * lowered, anchor: .top)
        .offset(y: -60 * raised)
        .background(Color(.sceneFloor))
        .clipped()
        .ignoresSafeArea()
    }
}

/// The track of a race as a scene, with its cars while the race is live.
struct TrackScene: View {
    let weekend: RaceWeekend
    var showsCars = true
    var selected: String?
    var height: CGFloat = 270
    let label: String

    var body: some View {
        HeroTrack(
            circuit: weekend.circuitImage, series: weekend.series, height: height, maxWidth: 330,
            weekend: showsCars ? weekend : nil, selected: selected
        )
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityHidden(false)
    }
}

// MARK: - Swipe back

/// The system turns off the swipe from the left edge on pages without its own back button. This turns it on again.
private struct SwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        private weak var previous: (any UIGestureRecognizerDelegate)?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let swipe = navigationController?.interactivePopGestureRecognizer, swipe.delegate !== self else { return }
            previous = swipe.delegate
            swipe.delegate = self
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            guard let swipe = navigationController?.interactivePopGestureRecognizer, swipe.delegate === self else { return }
            swipe.delegate = previous
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let navigation = navigationController else { return false }
            return navigation.viewControllers.count > 1 && navigation.transitionCoordinator == nil
        }
    }
}

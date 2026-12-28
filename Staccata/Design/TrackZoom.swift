//
//  TrackZoom.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Finds the track pictures on screen, so a page can grow out of the one that was tapped and drop back into it.
private final class TrackViews {
    static let shared = TrackViews()
    private let views = NSMapTable<NSString, UIView>.strongToWeakObjects()

    subscript(key: String) -> UIView? {
        get { views.object(forKey: key as NSString) }
        set { views.setObject(newValue, forKey: key as NSString) }
    }
}

/// A circuit picture that the zoom can pick up. UIKit needs a view of its own for that.
struct TrackPicture: View {
    let name: String
    /// Which picture this is. `nil` for pictures that never take part.
    var key: String?
    /// Width divided by height.
    var aspect: CGFloat = 4 / 3

    var body: some View {
        Color.clear
            .aspectRatio(aspect, contentMode: .fit)
            .overlay { TrackImageView(name: name, key: key) }
            .accessibilityHidden(true)
    }
}

private struct TrackImageView: UIViewRepresentable {
    let name: String
    let key: String?
    @Environment(\.seriesPalette) private var palette

    /// Which picture and color a view shows, or is about to.
    final class Coordinator {
        var wanted: String?
        var loading: Task<Void, Never>?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    static func dismantleUIView(_ view: UIImageView, coordinator: Coordinator) { coordinator.loading?.cancel() }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.isUserInteractionEnabled = false
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        if let key { TrackViews.shared[key] = view }
        let series = Series(picture: name), color = palette.custom(series), wanted = "\(name) \(color?.hex ?? "")"
        guard context.coordinator.wanted != wanted else { return }
        let isNew = context.coordinator.wanted == nil
        context.coordinator.wanted = wanted
        context.coordinator.loading?.cancel()
        if isNew || color == nil, let image = color.map({ SeriesPictures.shared.cached(name, in: $0) }) ?? UIImage(named: name) {
            show(image, in: view, fades: !isNew)
        } else if let color {
            context.coordinator.loading = Task {
                let image = await SeriesPictures.shared.load(name, of: series, in: color)
                if !Task.isCancelled { show(image, in: view, fades: true) }
            }
        }
    }

    /// A new color fades over the old one.
    private func show(_ image: UIImage?, in view: UIImageView, fades: Bool) {
        guard fades else { return view.image = image }
        UIView.transition(with: view, duration: 0.25, options: [.transitionCrossDissolve, .allowUserInteraction]) { view.image = image }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}

extension RaceWeekend {
    /// The key of this race's picture in one place in the app. `nil` when it has none to grow out of.
    func trackKey(in place: String) -> String? { circuitImage == nil ? nil : "\(place)-\(id)" }
}

extension EnvironmentValues {
    /// The key of the big track on the page that is being shown.
    @Entry var pageTrackKey: String?
}

extension View {
    /// Lets a pushed page grow out of the tapped track, and shrink back into it when it closes.
    /// Without a source the page slides in as usual.
    @ViewBuilder
    func trackZoom(from source: String?, page: String, isPanel: Bool = false) -> some View {
        if let source {
            environment(\.pageTrackKey, page)
                .background { TrackZoomInstaller(source: source, page: page, isPanel: isPanel).frame(width: 0, height: 0) }
        } else {
            self
        }
    }
}

/// SwiftUI's own zoom cannot line up a part of the page with its source, so this sets UIKit's on the page.
private struct TrackZoomInstaller: UIViewControllerRepresentable {
    let source: String
    let page: String
    let isPanel: Bool

    func makeUIViewController(context: Context) -> Controller { Controller(source: source, page: page, isPanel: isPanel) }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        private let source: String
        private let page: String
        private let isPanel: Bool
        private var hasOpened = false
        private var nextTap: Task<Void, Never>?

        /// When the track looks like it has landed. UIKit reports the end more than half a second later,
        /// once its spring has fully come to rest.
        private static let dropTime: TimeInterval = 0.23

        init(source: String, page: String, isPanel: Bool) {
            self.source = source
            self.page = page
            self.isPanel = isPanel
            super.init(nibName: nil, bundle: nil)
            view.isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func willMove(toParent parent: UIViewController?) {
            super.willMove(toParent: parent)
            if let parent { install(on: parent) }
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            // Also called when a swipe back is let go too early, or a page on top closes.
            guard !hasOpened, let transition = transitionCoordinator else { return }
            hasOpened = true
            tap(.lift)
            tap(.settle, after: transition.transitionDuration)
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            nextTap?.cancel()
            // Out of the stack means it is closing. SwiftUI does not set `isMovingFromParent`.
            guard let transition = transitionCoordinator,
                  navigationController?.viewControllers.contains(page(of: self)) != true else { return }
            if transition.isInteractive {
                transition.notifyWhenInteractionChanges { [weak self] context in
                    if !context.isCancelled { self?.drop() }
                }
            } else {
                drop()
            }
        }

        private func drop() {
            guard TrackViews.shared[source] != nil else { return }
            tap(.drop, after: Self.dropTime)
        }

        /// With Reduce Motion the page fades, so there is no movement to feel.
        private func tap(_ moment: TrackTap, after delay: TimeInterval = 0) {
            guard !UIAccessibility.isReduceMotionEnabled else { return }
            guard delay > 0 else { return moment.play() }
            // Holds on to nothing here, because the page may be gone before the track lands.
            nextTap = Task {
                try? await Task.sleep(for: .seconds(delay))
                if !Task.isCancelled { moment.play() }
            }
        }

        /// The whole pushed page that this sits in.
        private func page(of controller: UIViewController) -> UIViewController {
            var pushed = controller
            while let next = pushed.parent, !(next is UINavigationController) { pushed = next }
            return pushed
        }

        private func install(on controller: UIViewController) {
            let pushed = page(of: controller)
            let options = UIViewController.Transition.ZoomOptions()
            // Pulling down moves the panel on these pages, so only a swipe to the side goes back.
            if isPanel {
                options.interactiveDismissShouldBegin = { $0.willBegin && abs($0.velocity.dx) > abs($0.velocity.dy) }
            }
            options.alignmentRectProvider = { [page] context in
                let host: UIView = context.zoomedViewController.view
                guard let track = TrackViews.shared[page] else { return nil }
                host.layoutIfNeeded()
                let rect = track.convert(track.bounds, to: host)
                return rect.width > 1 && rect.intersects(host.bounds) ? rect : nil
            }
            pushed.preferredTransition = .zoom(options: options) { [source] _ in
                return TrackViews.shared[source]
            }
        }
    }
}

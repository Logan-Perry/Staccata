//
//  ProView.swift
//  Staccata
//

import SwiftUI

/// What Staccata Pro includes and costs, under a live track.
struct ProView: View {
    enum Billing { case yearly, monthly }

    @State private var billing: Billing
    @State private var showsPurchaseNote = false
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(billing: Billing = .yearly) {
        _billing = State(initialValue: billing)
    }

    var body: some View {
        PanelPage(
            title: PanelTitle(title: "Every lap, live", subtitle: "", style: .page),
            // With the live bar at the bottom the links under the price need more room.
            half: app.showsLiveBar ? 358 : 392, isMovable: false, sceneTop: 116
        ) {
            if let race = app.library.weekend("f1-2026-austria") {
                TrackScene(weekend: race, height: app.showsLiveBar ? 170 : 256, label: "Track, \(race.venueShort ?? race.title)")
            }
        } buttons: {
            EmptyView()
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    benefit("stopwatch", "Live timing in every series", "Positions, gaps and tires, lap by lap")
                    benefit("newspaper", "Full stories, no jumping out", "Read everything inside the app")
                    benefit("bell", "Live Activities", "The race on your Lock Screen")
                }
                .padding(.horizontal, Theme.textMargin)
                plans.padding(.top, 16)
                Button {
                    // A stand-in until StoreKit is connected.
                    app.plan.isPro = true
                    dismiss()
                } label: {
                    MainButtonLabel(title: "Start 7-Day Free Trial")
                }
                .buttonStyle(.pressable)
                .padding(.horizontal, Theme.margin)
                .padding(.top, 12)
                Text(billing == .yearly ? "Then $29.99 a year. Cancel anytime." : "Then $4.99 a month. Cancel anytime.")
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 9)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 24) { legalLinks }
                    VStack(spacing: 0) { legalLinks }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .purchaseNote(isPresented: $showsPurchaseNote)
        .sensoryFeedback(.selection, trigger: billing)
    }

    private func benefit(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .dynamicTypeSize(...DynamicTypeSize.large)
                .frame(width: 44, height: 44)
                .background(Color(.surfaceFill), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline).foregroundStyle(Color(.ink))
                Text(detail).font(.subheadline).foregroundStyle(Color(.inkSecondary))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var plans: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            PlanCard(name: "Yearly", price: "$29.99", detail: "$2.50 a month", badge: "SAVE 50%", isChosen: billing == .yearly) {
                billing = .yearly
            }
            PlanCard(name: "Monthly", price: "$4.99", detail: "Billed every month", badge: nil, isChosen: billing == .monthly) {
                billing = .monthly
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Theme.margin)
    }

    @ViewBuilder
    private var legalLinks: some View {
        link("Restore purchases") { showsPurchaseNote = true }
        link("Terms of use") { app.shell.push(.info(.terms)) }
        link("Privacy policy") { app.shell.push(.info(.privacy)) }
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Color(.brandAccent))
                .fixedSize()
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct PlanCard: View {
    let name: String
    let price: String
    let detail: String
    let badge: String?
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) { title; Spacer(minLength: 0); badgeLabel }
                    VStack(alignment: .leading, spacing: 4) { title; badgeLabel }
                }
                .frame(minHeight: 24)
                Text(price).font(.title2.bold()).foregroundStyle(Color(.ink))
                Text(detail).font(.subheadline).foregroundStyle(Color(.inkSecondary))
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
            .panelCard(radius: 26)
            .overlay {
                if isChosen { RoundedRectangle.card(26).strokeBorder(Color(.ink), lineWidth: 2) }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    private var title: some View {
        Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(Color(.ink)).fixedSize()
    }

    @ViewBuilder
    private var badgeLabel: some View {
        if let badge { Chip(text: badge, height: 22) }
    }
}

#if DEBUG
#Preview("Yearly, light") { PreviewApp(route: .pro) }
#Preview("Yearly, dark") { PreviewApp(route: .pro).preferredColorScheme(.dark) }
#Preview("Monthly") { ProView(billing: .monthly).loadedPreview() }
#Preview("Largest text") { PreviewApp(route: .pro).dynamicTypeSize(.accessibility5) }
#endif

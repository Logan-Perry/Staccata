//
//  ProView.swift
//  Staccata
//

import SwiftUI

/// What Staccata Pro includes and costs, under a live track.
struct ProView: View {
    @State private var billing: ProBilling
    @State private var showsPurchaseNote = false
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    init(billing: ProBilling = .yearly) {
        _billing = State(initialValue: billing)
    }

    var body: some View {
        PanelPage(
            title: PanelTitle(title: "Every lap, live", subtitle: "", style: .page),
            half: 392, isMovable: false, sceneTop: 116
        ) {
            if let race = app.library.weekend("f1-2026-austria") {
                TrackScene(weekend: race, height: 256, label: "Track, \(race.venueShort ?? race.title)")
            }
        } buttons: {
            EmptyView()
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                ProBenefits()
                ProPlans(billing: $billing).padding(.top, 16)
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
                Text("Then \(billing.price). Cancel anytime.")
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

enum ProBilling {
    case yearly, monthly

    var price: String { self == .yearly ? "$29.99 a year" : "$4.99 a month" }
}

/// The three things Pro adds.
struct ProBenefits: View {
    var spacing: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            benefit("stopwatch", "Live timing in every series", "Positions, gaps and tires, lap by lap")
            benefit("newspaper", "Full stories, no jumping out", "Read everything inside the app")
            benefit("bell", "Live Activities", "The race on your Lock Screen")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.textMargin)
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
}

/// By the year or by the month.
struct ProPlans: View {
    @Binding var billing: ProBilling
    var height: CGFloat = 104
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            PlanCard(name: "Yearly", price: "$29.99", detail: "$2.50 a month", badge: "SAVE 50%", height: height, isChosen: billing == .yearly) {
                billing = .yearly
            }
            PlanCard(name: "Monthly", price: "$4.99", detail: "Billed every month", badge: nil, height: height, isChosen: billing == .monthly) {
                billing = .monthly
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Theme.margin)
    }
}

private struct PlanCard: View {
    let name: String
    let price: String
    let detail: String
    let badge: String?
    let height: CGFloat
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
            .padding(.vertical, height < 100 ? 9 : 12)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: .infinity, alignment: .topLeading)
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

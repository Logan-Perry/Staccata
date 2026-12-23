//
//  ProView.swift
//  Staccata
//

import SwiftUI

/// What Staccata Pro includes and costs. Always dark.
struct ProView: View {
    enum Billing { case yearly, monthly }

    @State private var billing: Billing
    @State private var showsPurchaseNote = false
    @State private var infoPage: InfoPage?
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    /// At the largest text sizes the plans would fill the screen, so they scroll with the page.
    private var pinsPurchase: Bool { !typeSize.isAccessibilitySize }

    init(billing: Billing = .yearly) {
        _billing = State(initialValue: billing)
    }

    /// Second lines, #B8B0A8.
    fileprivate static let quiet = Color(red: 184 / 255, green: 176 / 255, blue: 168 / 255)

    var body: some View {
        GeometryReader { proxy in
            page(topInset: proxy.safeAreaInsets.top, hasHomeIndicator: proxy.safeAreaInsets.bottom > 0)
        }
        .background(.black)
        .overlay(alignment: .topLeading) { closeButton }
        .preferredColorScheme(.dark)
        .purchaseNote(isPresented: $showsPurchaseNote)
        .sheet(item: $infoPage) { page in
            NavigationStack { InfoPageView(page: page) }
        }
    }

    private func page(topInset: CGFloat, hasHomeIndicator: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Every lap, live")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 16)
                VStack(alignment: .leading, spacing: 18) {
                    benefit("stopwatch", "Live timing in every series", "Positions, gaps and tyres, lap by lap")
                    benefit("newspaper", "Full stories, no jumping out", "Read everything inside the app")
                    benefit("bell", "Live Activities", "The race on your Lock Screen")
                }
            }
            .padding(.horizontal, Theme.textMargin)
            .padding(.top, 336 - topInset)
            .padding(.bottom, 24)
            .frame(maxWidth: 500, alignment: .leading)
            .frame(maxWidth: .infinity)
            .background(alignment: .top) { picture.offset(y: -topInset) }
            if !pinsPurchase { purchase }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if pinsPurchase {
                // The links' own height already leaves room above the home indicator.
                purchase.padding(.bottom, hasHomeIndicator ? -14 : 0)
            }
        }
    }

    private var picture: some View {
        Color.clear
            .frame(height: 354)
            .overlay(alignment: .topLeading) {
                Image("brake")
                    .resizable()
                    .frame(width: 560, height: 560)
                    .offset(x: -88, y: -206)
            }
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: 140)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 96)
            }
            .clipped()
            .accessibilityHidden(true)
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Close")
        .padding(.leading, Theme.margin)
    }

    private func benefit(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline).foregroundStyle(.white)
                Text(detail).font(.subheadline).foregroundStyle(Self.quiet)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Plans, button and legal line

    private var purchase: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                PlanCard(name: "Yearly", price: "$29.99", detail: "$2.50 a month", badge: "Save 50%", isChosen: billing == .yearly) {
                    billing = .yearly
                }
                PlanCard(name: "Monthly", price: "$4.99", detail: "Billed every month", badge: nil, isChosen: billing == .monthly) {
                    billing = .monthly
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Button {
                // A stand-in until StoreKit is connected.
                app.plan.isPro = true
                dismiss()
            } label: {
                Text("Start 7-Day Free Trial")
                    .font(.headline)
                    .foregroundStyle(Color(red: 20 / 255, green: 17 / 255, blue: 14 / 255))
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(.white, in: .capsule)
                    .lightRim(in: Capsule())
            }
            .buttonStyle(.pressable)
            .padding(.top, 12)
            Text(billing == .yearly ? "Then $29.99 a year. Cancel anytime." : "Then $4.99 a month. Cancel anytime.")
                .font(.footnote)
                .foregroundStyle(Self.quiet)
                .multilineTextAlignment(.center)
                .padding(.top, 10)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 26) { legalLinks }
                VStack(spacing: 0) { legalLinks }
            }
        }
        .padding(.horizontal, Theme.margin)
        .padding(.top, 8)
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity)
        .background(.black)
        // Two plans side by side leave no room for the very largest sizes.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .sensoryFeedback(.selection, trigger: billing)
    }

    @ViewBuilder
    private var legalLinks: some View {
        link("Restore Purchases") { showsPurchaseNote = true }
        link("Terms of Use") { infoPage = .terms }
        link("Privacy Policy") { infoPage = .privacy }
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white)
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
            VStack(alignment: .leading, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 4) { title; Spacer(minLength: 0); badgeLabel }
                    VStack(alignment: .leading, spacing: 4) { title; badgeLabel }
                }
                .frame(minHeight: 22)
                Text(price)
                    .font(.title2.bold())
                    .padding(.top, 8)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(ProView.quiet)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 108, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.09), in: RoundedRectangle.card(26))
            .overlay {
                RoundedRectangle.card(26)
                    .strokeBorder(.white.opacity(isChosen ? 1 : 0.14), lineWidth: isChosen ? 2.5 : 1)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    private var title: some View {
        Text(name).font(.subheadline.weight(.semibold)).fixedSize()
    }

    @ViewBuilder
    private var badgeLabel: some View {
        if let badge {
            Text(badge)
                .font(.caption.bold())
                .foregroundStyle(Color(red: 28 / 255, green: 10 / 255, blue: 4 / 255))
                .fixedSize()
                .padding(.horizontal, 9)
                .frame(minHeight: 22)
                .background(Color(red: 1, green: 106 / 255, blue: 61 / 255), in: .capsule)
        }
    }
}

#if DEBUG
#Preview("Yearly") { ProView().loadedPreview() }
#Preview("Monthly") { ProView(billing: .monthly).loadedPreview() }
#Preview("Largest text") { ProView().loadedPreview().dynamicTypeSize(.accessibility5) }
#endif

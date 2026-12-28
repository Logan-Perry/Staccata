//
//  AppIconPicker.swift
//  Staccata
//

import SwiftUI

/// The brake pad or your own helmet, next to each other as they look on the Home Screen.
struct AppIconPicker: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            choice(.brakePad, "Brake Pad") { Image("icon-brake-pad").resizable() }
            choice(.helmet, "Your Helmet") { HelmetIcon(paint: app.settings.helmet, size: 66) }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
        .sensoryFeedback(.selection, trigger: app.icon.choice)
    }

    private func choice(_ choice: AppIcon.Choice, _ name: String, @ViewBuilder icon: () -> some View) -> some View {
        let isChosen = app.icon.choice == choice
        return Button { app.icon.choose(choice, helmet: app.settings.helmet) } label: {
            VStack(spacing: 6) {
                AppIconTile(isChosen: isChosen, content: icon)
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .multilineTextAlignment(.center)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name) icon")
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }
}

/// An icon with a ring around the chosen one.
private struct AppIconTile<Content: View>: View {
    let isChosen: Bool
    @ViewBuilder let content: Content
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        content
            .frame(width: 66, height: 66)
            .clipShape(RoundedRectangle.card(17))
            // A white icon on a white panel, or a black one on a dark panel, needs an edge.
            .overlay { RoundedRectangle.card(17).strokeBorder(Color(.hairline), lineWidth: 0.5) }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.1), radius: 5, y: 3)
            .frame(width: 78, height: 78)
            .overlay { RoundedRectangle.card(23).strokeBorder(Color(.ink), lineWidth: isChosen ? 2 : 0) }
            .accessibilityHidden(true)
    }
}

/// The helmet icon, drawn the way the real ones are, so it changes while you paint.
private struct HelmetIcon: View {
    let paint: HelmetPaint
    let size: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shades: [Double] = colorScheme == .dark ? [0x22, 0x22, 0x25, 0x0E, 0x0E, 0x10] : [0xFF, 0xFF, 0xFF, 0xF0, 0xF0, 0xF2]
        let colors = [0, 3].map { Color(red: shades[$0] / 255, green: shades[$0 + 1] / 255, blue: shades[$0 + 2] / 255) }
        LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            .overlay(alignment: .topLeading) {
                ZStack {
                    Image("helmet-body-\(paint.body.rawValue)").resizable().scaledToFit().id(paint.body).transition(.opacity)
                    Image("helmet-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit()
                        .id("stripe-\(paint.stripe.rawValue)").transition(.opacity)
                }
                .frame(width: 1.032 * size)
                .offset(x: -0.03 * size, y: 0.117 * size)
            }
    }
}

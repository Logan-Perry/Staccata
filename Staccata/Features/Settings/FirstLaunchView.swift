//
//  FirstLaunchView.swift
//  Staccata
//

import SwiftUI

/// Paint your helmet, once, before the app opens for the first time.
struct FirstLaunchView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack {
            PanelPage(
                title: PanelTitle(
                    title: "Paint your helmet", subtitle: "Pick a color for the helmet and the stripe.", style: .page
                ),
                half: 532, isMovable: false, showsClose: false
            ) {
                YourHelmet()
            } buttons: {
                Button("Skip", action: start)
                    .fontWeight(.semibold)
                    .tint(Color(.ink))
                    .accessibilityHint("Keeps this helmet")
            } content: {
                VStack(spacing: 14) {
                    HelmetPicker()
                    Button(action: start) { MainButtonLabel(title: "Continue") }
                        .buttonStyle(.pressable)
                        .padding(.horizontal, Theme.margin)
                }
                .padding(.top, 14)
            }
        }
        .accessibilityAddTraits(.isModal)
    }

    private func start() {
        withAnimation(.easeInOut(duration: 0.35)) { app.settings.hasStarted = true }
        Task { await app.syncRaceStarts() }
    }
}

#if DEBUG
#Preview("First launch, light") { FirstLaunchView().loadedPreview() }
#Preview("First launch, dark") { FirstLaunchView().loadedPreview().preferredColorScheme(.dark) }
#Preview("Largest text") { FirstLaunchView().loadedPreview().dynamicTypeSize(.accessibility5) }
#endif

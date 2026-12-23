//
//  CalendarEditor.swift
//  Staccata
//

import EventKit
import EventKitUI
import SwiftUI

/// The system's own event editor. It runs outside the app, so it needs no calendar permission.
struct CalendarEditor: UIViewControllerRepresentable {
    let weekend: RaceWeekend
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = weekend.title
        event.startDate = weekend.raceStart
        event.endDate = weekend.raceEnd
        event.location = weekend.place
        event.url = weekend.watch?.url

        let editor = EKEventEditViewController()
        editor.eventStore = store
        editor.event = event
        editor.editViewDelegate = context.coordinator
        return editor
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator { [onSave, dismiss] isSaved in
            if isSaved { onSave() }
            dismiss()
        }
    }

    final class Coordinator: NSObject, @MainActor EKEventEditViewDelegate {
        private let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) { self.onFinish = onFinish }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            onFinish(action == .saved)
        }
    }
}

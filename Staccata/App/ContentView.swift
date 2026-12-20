//
//  ContentView.swift
//  Staccata
//
//  Created by Logan Perry on 5/10/26.
//

import SwiftUI

enum AppTab: Hashable {
    case home, news, upcoming, results
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .home
    @State private var calendarViewModel = CalendarViewModel(dependencies: .live)

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house", value: .home) {
                HomeView(onShowUpcoming: { selectedTab = .upcoming })
            }
            Tab("News", systemImage: "text.document", value: .news) {
                ContentUnavailableView("News is coming soon", systemImage: "text.document", description: Text("Race news and headlines will show up here."))
            }
            Tab("Calendar", systemImage: "calendar", value: .upcoming) {
                CalendarScreen(viewModel: calendarViewModel)
            }
            Tab("Results", systemImage: "flag", value: .results) {
                ContentUnavailableView("Results are coming soon", systemImage: "flag", description: Text("Finishing orders and standings will show up here."))
            }
        }
    }
}

#Preview {
    ContentView()
}

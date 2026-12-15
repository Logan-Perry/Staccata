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
                Text("News")
            }
            Tab("Calendar", systemImage: "calendar", value: .upcoming) {
                CalendarScreen(viewModel: calendarViewModel)
            }
            Tab("Results", systemImage: "flag", value: .results) {
                Text("Results")
            }
        }
    }
}

#Preview {
    ContentView()
}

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

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house.fill", value: .home) {
                HomeView(onShowUpcoming: { selectedTab = .upcoming })
            }
            Tab("News", systemImage: "newspaper", value: .news) {
                Text("News")
            }
            Tab("Calander", systemImage: "calendar", value: .upcoming) {
                Text("Calander")
            }
            Tab("Results", systemImage: "flag.pattern.checkered", value: .results) {
                Text("Results")
            }
        }
    }
}

#Preview {
    ContentView()
}

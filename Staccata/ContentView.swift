//
//  ContentView.swift
//  StaccataMotorsport
//
//  Created by Logan Perry on 5/10/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") {
                Text("Home")
            }
            Tab("News", systemImage: "newspaper") {
                Text("News")
            }
            Tab("Upcoming", systemImage: "calendar") {
                Text("Upcoming")
            }
            Tab("Results", systemImage: "flag.pattern.checkered") {
                Text("Results")
            }
        }
    }
}

#Preview {
    ContentView()
}

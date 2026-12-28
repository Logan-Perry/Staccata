//
//  StaccataApp.swift
//  Staccata
//
//  Created by Logan Perry on 5/10/26.
//

import SwiftUI

@main
struct StaccataMotorsportApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            RestartableApp()
            #else
            ContentView(app: .shared)
            #endif
        }
    }
}

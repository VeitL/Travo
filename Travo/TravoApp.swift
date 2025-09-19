//
//  TravoApp.swift
//  Travo
//
//  Created by Guanchenulous on 18.09.25.
//

import SwiftUI

@main
struct TravoApp: App {
    @StateObject private var tripViewModel = TripViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(tripViewModel)
                .preferredColorScheme(.none) // Respects system setting
        }
    }
}

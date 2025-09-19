//
//  ContentView.swift
//  Travo
//
//  Created by Guanchenulous on 18.09.25.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var tripViewModel: TripViewModel
    
    var body: some View {
        TripListView()
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(TripViewModel())
    }
}

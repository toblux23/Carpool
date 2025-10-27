//
//  Briones_CarpoolApp.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/2/25.
//

import SwiftUI

@main
struct Briones_CarpoolApp: App {
    @StateObject var supabaseService = SupabaseService.shared
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(supabaseService)
        }
    }
}

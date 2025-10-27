//
//  rootView.swift
//  Briones_Carpool
//
//  Created by STUDENT on 9/24/25.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var supabaseService: SupabaseService

    var body: some View {
        Group {
            if !supabaseService.isAuthenticated {
                ContentView()
            } else if !supabaseService.isProfileCompleted {
                MultiStepProfileSetupView {
                    // Profile completion is handled in SupabaseService
                }
            } else {
                MainContainerView()
            }
        }
    }
}

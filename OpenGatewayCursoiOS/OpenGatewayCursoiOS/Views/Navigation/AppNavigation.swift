//
//  AppNavigation.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct AppNavigation: View {
    @Environment(\.horizontalSizeClass) var sizeClass
    
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
                    .tag("Home")
            }
            Tab("Caronas", systemImage: "car") {
                RideView()
                    .tag("Ride")
            }
            Tab("Perfil", systemImage: "person") {
                ProfileView()
                    .tag("Profile")
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

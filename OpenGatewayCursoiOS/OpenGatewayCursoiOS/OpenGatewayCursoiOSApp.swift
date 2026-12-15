//
//  OpenGatewayCursoiOSApp.swift
//  OpenGatewayCursoiOS
//
//  Created by Paulo Siécola on 16/06/26.
//

import SwiftUI
import OSLog

@main
struct OpenGatewayCursoiOSApp: App {
    private var configurationManager = ConfigurationManager.shared
    @State private var authenticationManager = AuthenticationManager.shared
    private var userPhoneInfoManager = UserPhoneInfoManager.shared
    private var kycMatchManager = KycMatchManager.shared
    private var rideManager = RideManager.shared

    private let logger = Logger(
        subsystem: "CursoOpenGatewayApp",
        category: "Startup"
    )

    var body: some Scene {
        WindowGroup {
            if authenticationManager
                .isStarting
            {
                LaunchView()
                    .onAppear {
                        Task {
                            self.configurationManager
                                .initializeApp()
                        }
                    }
            } else {
                switch authenticationManager.authState {
                    case .signIn:
                        SignInView()
                    case .loggedIn:
                        AppNavigation()
                }

            }
        }
        .environment(authenticationManager)
        .environment(userPhoneInfoManager)
        .environment(kycMatchManager)
        .environment(rideManager)
    }
}

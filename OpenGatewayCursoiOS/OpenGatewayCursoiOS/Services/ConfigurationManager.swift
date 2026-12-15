//
//  ConfigurationManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 15/09/25.
//

import Foundation
import OSLog
import SwiftData

struct AppInfo {
    static let version: String = "1.0.0"
    static let basePackage: String = "br.inatel.opengatewaycourse"
}

struct AppConfig {
    // TODO: fill in your environment settings (see README)
    static let awsRegion = "us-west-2"
    static let cognitoClientId = "<COGNITO_APP_CLIENT_ID>"
    static let mobileBaseUrl = "https://<MOBILE_API_HOST>/dev/"
    static let authorizationCodeBaseUrl = "https://<AUTHORIZATION_CODE_API_HOST>/dev/"
}

final class ConfigurationManager {
    static let shared = ConfigurationManager()
   
    private let logger = Logger(
        subsystem: "ConfigurationManager",
        category: "Configuration"
    )

    private init() {
        
    }

    func initializeApp() {
        Task {
            NetworkManager.shared.initialize()
            await AuthenticationManager.shared.initialize()
            UserPhoneInfoManager.shared.initialize()
            KycMatchManager.shared.initialize()
            RideManager.shared.initialize()
        }
    }
}

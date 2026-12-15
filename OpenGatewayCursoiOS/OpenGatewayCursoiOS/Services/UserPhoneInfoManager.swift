//
//  UserPhoneInfoManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import Foundation
import OSLog
import SwiftData

enum UserPhoneInfoGrantedScope: String, CaseIterable, Codable {
    case READ = "READ"
    case READ_WRITE = "READ_WRITE"
}

struct UserPhoneInfoApiResponse: Codable {
    let id: String
    let phoneNumber: String
    let createdAt: Double
    let grantedScope: UserPhoneInfoGrantedScope
    let latestOpenGatewayVerification: Double?
    let isSimSwapValid: Bool?
    let latestSimSwapChange: Double?
    let isDeviceSwapValid: Bool?
    let latestDeviceSwap: Double?
    let isNumberVerificationValid: Bool?
}

struct UserPhoneInfoModel {
    var id: String = ""
    var phoneNumber: String = ""
    var createdAt: Double = 0.0
    var grantedScope: UserPhoneInfoGrantedScope = .READ
    var latestOpenGatewayVerification: Double? = nil
    var isSimSwapValid: Bool? = nil
    var latestSimSwapChange: Double? = nil
    var isDeviceSwapValid: Bool? = nil
    var latestDeviceSwap: Double? = nil
    var isNumberVerificationValid: Bool? = nil
}

@Observable
final class UserPhoneInfoManager {
    static let shared = UserPhoneInfoManager()

    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "UserPhoneInfoManager",
        category: "UserPhoneInfoManager"
    )

    private(set) var userPhoneInfo = UserPhoneInfoModel()
    
    private init() {
    }
    
    func initialize() {
    }
        
    func fetchUserPhoneInfo() async -> UserPhoneInfoApiResponse? {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(AppConfig.mobileBaseUrl)userphonesinfo")
        else {
            return nil
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.addValue(accessToken, forHTTPHeaderField: "Authorization")
        request.httpMethod = "GET"

        guard
            let (data, response) = try? await URLSession.shared.data(
                for: request
            )
        else {
            logger.error("Error...")
            return nil
        }

        guard let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 200,
            let userPhoneInfoApiResponse = try? JSONDecoder().decode(
                UserPhoneInfoApiResponse.self,
                from: data
            )
        else {
            let httpResponse = response as? HTTPURLResponse
            logger.error("Error - response code: \(httpResponse!.statusCode)")
            return nil
        }

        self.userPhoneInfo.id = userPhoneInfoApiResponse.id
        self.userPhoneInfo.phoneNumber = userPhoneInfoApiResponse.phoneNumber
        self.userPhoneInfo.createdAt = userPhoneInfoApiResponse.createdAt
        self.userPhoneInfo.grantedScope = userPhoneInfoApiResponse.grantedScope
        self.userPhoneInfo.latestOpenGatewayVerification = userPhoneInfoApiResponse.latestOpenGatewayVerification
        self.userPhoneInfo.isSimSwapValid = userPhoneInfoApiResponse.isSimSwapValid
        self.userPhoneInfo.latestSimSwapChange = userPhoneInfoApiResponse.latestSimSwapChange
        self.userPhoneInfo.isDeviceSwapValid = userPhoneInfoApiResponse.isDeviceSwapValid
        self.userPhoneInfo.latestDeviceSwap = userPhoneInfoApiResponse.latestDeviceSwap
        self.userPhoneInfo.isNumberVerificationValid = userPhoneInfoApiResponse.isNumberVerificationValid
                        
        return userPhoneInfoApiResponse
    }
    
    func getUserPhoneInfo() -> UserPhoneInfoModel? {
        return self.userPhoneInfo
    }
        
    func deleteUserPhoneInfo() {
        self.userPhoneInfo = UserPhoneInfoModel()
    }
}

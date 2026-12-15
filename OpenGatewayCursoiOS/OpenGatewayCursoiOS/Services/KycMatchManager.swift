//
//  KycMatchManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import Foundation
import OSLog
import SwiftData

enum KycMatchOperationResult {
    case ok(KycMatchModel)
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
}

struct KycMatchApiRequest: Codable {
    var transactionId: String
    var name: String? = nil
    var idDocument: String? = nil
    var email: String? = nil
    var streetName: String? = nil
    var streetNumber: String? = nil
}

struct KycMatchDataValidationApiResponse: Codable {
    var content: String
    var match: Bool
    var matchScore: Int
    var isApproved: Bool
    var isChecked: Bool
    var isAvailable: Bool
}

struct KycMatchApiResponse: Codable {
    var validatedAt: Double
    var idDocument: KycMatchDataValidationApiResponse? = nil
    var name: KycMatchDataValidationApiResponse? = nil
    var streetName: KycMatchDataValidationApiResponse? = nil
    var streetNumber: KycMatchDataValidationApiResponse? = nil
    var email: KycMatchDataValidationApiResponse? = nil
}

struct KycMatchDataValidationModel: Codable {
    var content: String = ""
    var match: Bool = false
    var matchScore: Int = 0
    var isApproved: Bool = false
    var isChecked: Bool = false
    var isAvailable: Bool = false
}

struct KycMatchModel {
    var validatedAt: Double = 0
    var idDocument: KycMatchDataValidationModel = KycMatchDataValidationModel()
    var name: KycMatchDataValidationModel = KycMatchDataValidationModel()
    var streetName: KycMatchDataValidationModel = KycMatchDataValidationModel()
    var streetNumber: KycMatchDataValidationModel = KycMatchDataValidationModel()
    var email: KycMatchDataValidationModel = KycMatchDataValidationModel()
}

@Observable
final class KycMatchManager {
    static let shared = KycMatchManager()
    
    private(set) var kycMatchModel = KycMatchModel()

    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let networkManager = NetworkManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "KycMatchManager",
        category: "KycMatchManager"
    )
             
    private init() {
    }
    
    func initialize() {
    }

    func validateKycMatch(editableKycMatchFields: EditableKycMatchFields) async -> KycMatchOperationResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: "KYC Match failed",
                description: "Turn off your WiFi connection and turn on your mobile network"
            )
        }

        do {
            guard let accessToken = await authenticationManager.getAccessToken()
            else {
                return .error(title: "KYC Match failed", description: "There is no access token available.")
            }

            guard let url = URL(string: "\(AppConfig.mobileBaseUrl)userregistration")
            else {
                return .error(title: "KYC Match failed", description: "There is no access token available.")
            }

            let transactionResponse = try await self.authenticationManager.callAuthCodeTransactionAPI(
                phoneNumber: authenticationManager.phoneNumber,
                flowType: .USER_REGISTRATION
            )

            logger.info("Requesting the authorization code")
            let authCodeStateRequest = AuthCodeStateRequest(phoneNumber: authenticationManager.phoneNumber, transactionId: transactionResponse.transactionId, authorizationCodeFlow: .USER_REGISTRATION)
            try await authenticationManager.requestAuthorizationCode(baseUrl: transactionResponse.baseUrl, clientId: transactionResponse.clientId, authCodeStateRequest: authCodeStateRequest)

            let kycMatchApiRequest = KycMatchApiRequest(
                transactionId: transactionResponse.transactionId,
                name: !editableKycMatchFields.name.isEmpty ? editableKycMatchFields.name : nil,
                idDocument: !editableKycMatchFields.idDocument.isEmpty ? editableKycMatchFields.idDocument : nil,
                email: !editableKycMatchFields.email.isEmpty ? editableKycMatchFields.email : nil,
                streetName: !editableKycMatchFields.streetName.isEmpty ? editableKycMatchFields.streetName : nil,
                streetNumber: !editableKycMatchFields.streetNumber.isEmpty ? editableKycMatchFields.streetNumber : nil,
            )

            var request = URLRequest(url: url)
            request.timeoutInterval = 60
            request.addValue(accessToken, forHTTPHeaderField: "Authorization")
            request.httpBody = try? JSONEncoder().encode(kycMatchApiRequest)
            request.httpMethod = "POST"
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type"
            )

            guard
                let (data, response) = try? await URLSession.shared.data(
                    for: request
                )
            else {
                logger.error("Error...")
                return .error(title: "KYC Match failed", description: "Failed to execute the network request.")
            }
           
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200,
                  let kycMatchApiResponse = try? JSONDecoder().decode(
                      KycMatchApiResponse.self,
                      from: data
                  )
            else {
                let httpResponse = response as? HTTPURLResponse
                if let responseString = String(data: data, encoding: .utf8) {
                    logger.error("Response body: \(responseString)")
                }
                logger.error("Error - response code: \(httpResponse!.statusCode)")
                return .error(title: "KYC Match failed", description: "Failed to parse the response")
            }

            kycMatchApiResponseToKycMatchModel(userName: authenticationManager.userName, kycMatchApiResponse: kycMatchApiResponse)
                                   
            return .ok(self.kycMatchModel)
        } catch {
            return .error(
                title: "KYC Match failed",
                description: "Failed to execute the KYC Match: \(error)"
            )
        }
    }
     
    func fetchKycMatch() async -> KycMatchModel? {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(AppConfig.mobileBaseUrl)userregistration")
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
              let kycMatchApiResponse = try? JSONDecoder().decode(
                KycMatchApiResponse.self,
                from: data
              )
        else {
            let httpResponse = response as? HTTPURLResponse
            logger.error("Error - response code: \(httpResponse!.statusCode)")
            return nil
        }
                
        kycMatchApiResponseToKycMatchModel(userName: authenticationManager.userName, kycMatchApiResponse: kycMatchApiResponse)
                               
        return self.kycMatchModel
    }
    
    func getKycMatch(userName: String) -> KycMatchModel? {
        self.kycMatchModel
    }
       
    func deleteKycMatch() {
        self.kycMatchModel = KycMatchModel()
    }

    private func kycMatchModelToKycMatchApiRequest(kycMatchModel: KycMatchModel, transactionId: String) -> KycMatchApiRequest {
        return KycMatchApiRequest(
            transactionId: transactionId,
            name: kycMatchModel.name.content,
            idDocument: kycMatchModel.idDocument.content,
            email: kycMatchModel.email.content,
            streetName: kycMatchModel.streetName.content,
            streetNumber: kycMatchModel.streetNumber.content,
        )
    }
        
    private func kycMatchApiResponseToKycMatchModel(userName: String, kycMatchApiResponse: KycMatchApiResponse) {
        self.kycMatchModel.validatedAt = kycMatchApiResponse.validatedAt
        self.kycMatchModel.idDocument = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.idDocument)
        self.kycMatchModel.name = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.name)
        self.kycMatchModel.streetName = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.streetName)
        self.kycMatchModel.streetNumber = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.streetNumber)
        self.kycMatchModel.email = self.kycMatchDataValidationApiResponseToKycMatchDataValidationModel(kycMatchApiResponse.email)
    }
    
    private func kycMatchDataValidationApiResponseToKycMatchDataValidationModel(_ kycMatchDataValidationApiResponse: KycMatchDataValidationApiResponse?) -> KycMatchDataValidationModel {
        guard let kycMatchData = kycMatchDataValidationApiResponse else {
            return KycMatchDataValidationModel()
        }
        return KycMatchDataValidationModel(
            content: kycMatchData.content,
            match: kycMatchData.match,
            matchScore: kycMatchData.matchScore,
            isApproved: kycMatchData.isApproved,
            isChecked: kycMatchData.isChecked,
            isAvailable: kycMatchData.isAvailable
        )
    }
}

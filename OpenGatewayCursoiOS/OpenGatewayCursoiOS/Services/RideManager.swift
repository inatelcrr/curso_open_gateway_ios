//
//  RideManager.swift
//  OpenGatewayCursoiOS
//
//  Created by Paulo Siécola on 19/06/26.
//

import Foundation
import OSLog

struct RideSharingApiDto: Codable {
    let id: String
    let destination: String
    let origin: String
    let car: String
    let driver: String
    let driverPhoneNumber: String
}

struct RideSharingRequest: Codable {
    let rideId: String
    let transactionId: String
}

struct PassengerVerifications: Codable {
    var phoneNumberVerified: Bool? = nil
    var simSwapValid: Bool? = nil
    var deviceSwapValid: Bool? = nil
    var userRegistrationValid: Bool? = nil
    var approved: Bool? = nil
}

struct DriverVerifications: Codable {
    var simSwaped: Bool? = nil
    var callInProgress: Bool? = nil
    var kycTenureValid: Bool? = nil
}

enum RideSharingErrorStatus: String, Codable {
    case NONE
    case TRANSACTION_NOT_FOUND
    case WRONG_FLOW_TYPE
    case WRONG_PHONE_NUMBER
    case NO_AUTHORIZATION_CODE
    case RIDE_NOT_FOUND
    case PASSENGER_REGISTRATION_NOT_FOUND
    case PASSENGER_NAME_NOT_MATCH
    case PASSENGER_DOCUMENT_NOT_MATCH
    case PASSENGER_VERIFICATIONS_FAILED
}

struct RideSharingResponse: Codable {
    let rideId: String
    var passengerVerifications: PassengerVerifications? = nil
    var driverVerifications: DriverVerifications? = nil
    let errorStatus: RideSharingErrorStatus
}

enum TakeRideResult {
    case completed(RideSharingResponse)
    case tooManyRequests
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
}

@Observable
final class RideManager {
    static let shared = RideManager()

    private(set) var rides: [RideSharingApiDto] = []

    @ObservationIgnored
    private let authenticationManager = AuthenticationManager.shared

    @ObservationIgnored
    private let networkManager = NetworkManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "RideManager",
        category: "RideManager"
    )

    private init() {}

    func initialize() {}

    func fetchRides() async -> [RideSharingApiDto] {
        guard let accessToken = await authenticationManager.getAccessToken(),
              let url = URL(string: "\(AppConfig.mobileBaseUrl)ridesharing")
        else { return [] }

        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.addValue(accessToken, forHTTPHeaderField: "Authorization")
        request.httpMethod = "GET"

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200,
              let result = try? JSONDecoder().decode([RideSharingApiDto].self, from: data)
        else {
            logger.error("Failed to fetch rides")
            return []
        }

        self.rides = result
        return result
    }

    func takeRide(rideId: String) async -> TakeRideResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: "Falha ao verificar carona",
                description: "Desligue sua conexão WiFi e ligue sua rede móvel"
            )
        }

        do {
            guard let accessToken = await authenticationManager.getAccessToken(),
                  let url = URL(string: "\(AppConfig.mobileBaseUrl)ridesharing")
            else {
                return .error(title: "Falha ao verificar carona", description: "Token de acesso indisponível.")
            }

            let transactionResponse = try await authenticationManager.callAuthCodeTransactionAPI(
                phoneNumber: authenticationManager.phoneNumber,
                flowType: .RIDE_SHARING
            )

            logger.info("Requesting the authorization code")
            let authCodeStateRequest = AuthCodeStateRequest(
                phoneNumber: authenticationManager.phoneNumber,
                transactionId: transactionResponse.transactionId,
                authorizationCodeFlow: .RIDE_SHARING
            )
            try await authenticationManager.requestAuthorizationCode(
                baseUrl: transactionResponse.baseUrl,
                clientId: transactionResponse.clientId,
                authCodeStateRequest: authCodeStateRequest
            )

            let body = RideSharingRequest(rideId: rideId, transactionId: transactionResponse.transactionId)

            var request = URLRequest(url: url)
            request.timeoutInterval = 60
            request.addValue(accessToken, forHTTPHeaderField: "Authorization")
            request.httpBody = try? JSONEncoder().encode(body)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let httpResponse = response as? HTTPURLResponse
            else {
                return .error(title: "Falha ao verificar carona", description: "Falha na requisição.")
            }

            if httpResponse.statusCode == 429 {
                return .tooManyRequests
            }

            guard httpResponse.statusCode == 200,
                  let rideSharingResponse = try? JSONDecoder().decode(RideSharingResponse.self, from: data)
            else {
                return .error(title: "Falha ao verificar carona", description: "Falha ao escolher uma carona.")
            }

            return .completed(rideSharingResponse)
        } catch {
            return .error(title: "Falha ao verificar carona", description: "Erro: \(error.localizedDescription)")
        }
    }
}

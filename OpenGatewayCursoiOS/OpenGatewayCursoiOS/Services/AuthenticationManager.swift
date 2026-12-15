//
//  AuthenticationManager.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 15/09/25.
//

import AWSCognitoIdentityProvider
import Foundation
import JWTDecode
import Network
import OSLog
import UIKit

enum AuthOperationResult {
    case ok
    case error(title: String, description: String)
    case noMobileConnection(title: String, description: String)
}

enum UserRegisteredResult {
    case yes
    case no
    case error(title: String, description: String)
}
    
struct AuthCodeTransactionRequest: Codable {
    let phoneNumber: String
    let flowType: AuthorizationCodeFlow
}

struct AuthCodeTransactionResponse: Codable {
    let transactionId: String
    let expiresInSeconds: Int
    let baseUrl: String
    let clientId: String
    let callbackUrl: String
    let state: String
}

enum AuthorizationCodeFlow: String, CaseIterable, Codable {
    case SIGNIN = "SIGNIN"
    case SIGNUP = "SIGNUP"
    case USER_REGISTRATION = "USER_REGISTRATION"
    case RIDE_SHARING = "RIDE_SHARING"
}

struct SignInAnswer: Codable {
    let transactionId: String
    let flowType: AuthorizationCodeFlow
}

struct AuthCodeStateRequest: Codable {
    let phoneNumber: String
    let transactionId: String
    let authorizationCodeFlow: AuthorizationCodeFlow
}

enum AuthState {
    case signIn
    case loggedIn
}

@Observable final class AuthenticationManager: @unchecked Sendable {
    static let shared = AuthenticationManager()

    private(set) var isStarting = true
    private(set) var isLogged: Bool = false
    private(set) var authState: AuthState = .signIn

    @ObservationIgnored
    private(set) var phoneNumber: String = ""
    @ObservationIgnored
    private(set) var userName: String = ""
    @ObservationIgnored
    private(set) var accessToken: String?
    @ObservationIgnored
    private var expiresAt: Date?
    @ObservationIgnored
    private let keychainManager = KeychainManager.shared
    @ObservationIgnored
    private let networkManager = NetworkManager.shared
    @ObservationIgnored
    private let configurationManager = ConfigurationManager.shared

    @ObservationIgnored
    private let logger = Logger(
        subsystem: "AuthenticationManager",
        category: "Authentication"
    )

    private init() {
    }

    func initialize() async {
        await self.fetchAuthUser()
        Task { @MainActor in
            self.isStarting = false
        }
    }

    @MainActor
    private func setUserLoggedIn(
        phoneNumber: String,
        userName: String,
        expiresAt: Date,
        accessToken: String
    ) {
        self.phoneNumber = phoneNumber
        self.userName = userName
        self.expiresAt = expiresAt
        self.accessToken = accessToken
        self.authState = .loggedIn
        self.isLogged = true
    }
     
    @MainActor
    private func clearUserAuthenticationInfo() {
        self.keychainManager.clearKeychainStore()
        self.isLogged = false
        self.phoneNumber = ""
        self.userName = ""
        self.authState = .signIn
        self.expiresAt = nil
        self.accessToken = nil
    }

    private func setUserLoggedOut() async {
        if case .loggedIn = self.authState {
            UserPhoneInfoManager.shared.deleteUserPhoneInfo()
            KycMatchManager.shared.deleteKycMatch()
            
            self.clearUserAuthenticationInfo()
        }
    }

    func fetchAuthUser(forceRefresh: Bool = false) async {
        guard let accessToken = keychainManager.getValue(forKey: .accessToken),
            let idToken = keychainManager.getValue(forKey: .idToken)
        else {
            await self.setUserLoggedOut()
            return
        }

        guard let decodedIdToken = try? decode(jwt: idToken),
            let decodedAccessToken = try? decode(jwt: accessToken),
            let userName = decodedIdToken["cognito:username"].string,
            let phoneNumber = decodedIdToken["phone_number"].string,
            let accessTokenExpiresAt = decodedAccessToken.expiresAt
        else {
            await self.setUserLoggedOut()
            return
        }

        if accessTokenExpiresAt < .now.addingTimeInterval(1 * 60) {
            if forceRefresh {
                guard
                    let refreshToken = keychainManager.getValue(
                        forKey: .refreshToken
                    ),
                    let decodedRefreshToken = try? decode(jwt: refreshToken),
                    let refreshTokenExpiresAt = decodedRefreshToken.expiresAt
                else {
                    await self.setUserLoggedOut()
                    return
                }

                if refreshTokenExpiresAt < .now.addingTimeInterval(1 * 60)
                {
                    await self.setUserLoggedOut()
                    return
                }

                if case .ok = await self.refreshToken(
                    refreshToken: refreshToken
                ) {
                    await self.fetchAuthUser(forceRefresh: false)
                } else {
                    await self.setUserLoggedOut()
                    return
                }
            } else {
                await self.setUserLoggedOut()
                return
            }
        }

        self.setUserLoggedIn(
            phoneNumber: phoneNumber,
            userName: userName,
            expiresAt: accessTokenExpiresAt,
            accessToken: accessToken
        )
    }

    private func refreshToken(refreshToken: String) async -> AuthOperationResult
    {
        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: AppConfig.awsRegion
                )

            let input = InitiateAuthInput(
                authFlow: .refreshTokenAuth,
                authParameters: ["REFRESH_TOKEN": refreshToken],
                clientId: AppConfig.cognitoClientId
            )

            let response = try await cognitoClient.initiateAuth(input: input)

            if let authResult = response.authenticationResult {
                if let newAccessToken = authResult.accessToken {
                    self.accessToken = newAccessToken
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newAccessToken,
                        forKey: .accessToken
                    )
                } else {
                    self.accessToken = nil
                    let _ = self.keychainManager.deleteValue(
                        forKey: .accessToken
                    )
                }

                if let newIdToken = authResult.accessToken {
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newIdToken,
                        forKey: .idToken
                    )
                } else {
                    let _ = self.keychainManager.deleteValue(forKey: .idToken)
                }

                if let newRefreshToken = authResult.refreshToken {
                    let _ = self.keychainManager.saveOrUpdateValue(
                        value: newRefreshToken,
                        forKey: .refreshToken
                    )
                } else {
                    let _ = self.keychainManager.deleteValue(
                        forKey: .refreshToken
                    )
                }
                return .ok
            } else {
                return .error(
                    title: "Operation failed",
                    description: "Failed to refresh the token"
                )
            }
        } catch {
            return .error(
                title: "Operation failed",
                description: "Failed to refresh the token"
            )
        }
    }
    
    func signOut() async throws -> AuthOperationResult {
        guard
            let accessToken = self.keychainManager.getValue(
                forKey: .accessToken
            )
        else {
            await self.setUserLoggedOut()
            return .error(
                title: "Sign out failed",
                description: "No access token found"
            )
        }

        let cognitoClient =
            try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                region: AppConfig.awsRegion
            )

        let input = GlobalSignOutInput(accessToken: accessToken)

        let _ = try? await cognitoClient.globalSignOut(input: input)
        await self.setUserLoggedOut()
        return .ok
    }
    
    func getAccessToken() async -> String? {
        if let expiresAt = self.expiresAt {
            if expiresAt < .now.addingTimeInterval((1 * 60)) {
                await fetchAuthUser(forceRefresh: true)
            }
        }

        if let accessToken = self.accessToken {
            return accessToken
        } else {
            await fetchAuthUser(forceRefresh: true)
            return accessToken
        }
    }

    func isUserRegistered(phoneNumber: String) async -> UserRegisteredResult {
        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: AppConfig.awsRegion
                )

            logger.info("Initiating the authentication process")
            let initRequest = InitiateAuthInput(
                authFlow: .customAuth,
                authParameters: ["USERNAME": phoneNumber],
                clientId: AppConfig.cognitoClientId
            )
            let _ = try await cognitoClient.initiateAuth(
                input: initRequest
            )
            return .yes
        } catch _ as UserNotFoundException {
            logger.info("User not found")
            return .no
        } catch {
            logger.error("Failed to check if the user is registered")
            return .error(
                title: "Sign in failed",
                description: "Failed to check if the user is registered"
            )
        }
    }

    func signIn(phoneNumber: String) async -> AuthOperationResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: "Sign in failed",
                description: "Turn off your WiFi connection and turn on your mobile network"
            )
        }
        
        var transactionId = ""
        do {
            logger.info("Requesting the transactionId")
            let transactionResponse = try await self.callAuthCodeTransactionAPI(
                phoneNumber: phoneNumber,
                flowType: .SIGNIN
            )
            
            transactionId = transactionResponse.transactionId

            logger.info("Requesting the authorization code")
            let authCodeStateRequest = AuthCodeStateRequest(phoneNumber: phoneNumber, transactionId: transactionId, authorizationCodeFlow: .SIGNIN)
            try await self.requestAuthorizationCode(baseUrl: transactionResponse.baseUrl, clientId: transactionResponse.clientId, authCodeStateRequest: authCodeStateRequest)
        } catch {
            return .error(
                title: "Sign in failed",
                description: "Failed to start the authentication transaction"
            )
        }

        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: AppConfig.awsRegion
                )

            logger.info("Initiating the authentication process")
            let initRequest = InitiateAuthInput(
                authFlow: .customAuth,
                authParameters: ["USERNAME": phoneNumber],
                clientId: AppConfig.cognitoClientId
            )
            let initResponse = try await cognitoClient.initiateAuth(
                input: initRequest
            )

            logger.info("Authenticating")
            let answer = SignInAnswer(transactionId: transactionId, flowType: .SIGNIN)
            let challengeRequest = RespondToAuthChallengeInput(
                challengeName: .customChallenge,
                challengeResponses: [
                    "USERNAME": phoneNumber,
                    "ANSWER": String(data: try JSONEncoder().encode(answer), encoding: .utf8) ?? ""
                ],
                clientId: AppConfig.cognitoClientId,
                session: initResponse.session
            )
            let finalResponse = try await cognitoClient.respondToAuthChallenge(
                input: challengeRequest
            )

            if let authenticationResult = finalResponse.authenticationResult,
                let accessToken = authenticationResult.accessToken,
                let idToken = authenticationResult.idToken,
                let refreshToken = authenticationResult.refreshToken
            {
                logger.info("User authenticated")
                let _ = self.keychainManager.saveOrUpdateValue(
                    value: accessToken,
                    forKey: .accessToken
                )
                let _ = self.keychainManager.saveOrUpdateValue(
                    value: idToken,
                    forKey: .idToken
                )
                let _ = self.keychainManager.saveOrUpdateValue(
                    value: refreshToken,
                    forKey: .refreshToken
                )
                
                await self.fetchAuthUser()
                                                
                return .ok
            } else {
                logger.error("Sign in failed")
                return .error(title: "Sign in failed", description: "")
            }
        } catch _ as NotAuthorizedException {
            logger.error("Invalid credentials or challenge answer")
            return .error(
                title: "Sign in failed",
                description: "Invalid credentials or challenge answer"
            )
        } catch _ as CodeMismatchException {
            logger.error("Wrong verification code")
            return .error(
                title: "Sign in failed",
                description: "Wrong verification code"
            )
        } catch _ as ExpiredCodeException {
            logger.error("Challenge expired")
            return .error(
                title: "Sign in failed",
                description: "Challenge expired"
            )
        } catch _ as TooManyRequestsException {
            logger.error("Rate limit exceeded")
            return .error(
                title: "Sign in failed",
                description: "Rate limit exceeded"
            )
        } catch {
            logger.error("Failed to sign in the user")
            return .error(
                title: "Sign in failed",
                description: "Failed to sign in the user"
            )
        }
    }

    @discardableResult
    func signUp(phoneNumber: String) async -> AuthOperationResult {
        let isConnectedOnlyToCellular = await networkManager.isConnectedOnlyToCellular()
        if !isConnectedOnlyToCellular {
            return .noMobileConnection(
                title: "Sign up failed",
                description: "Turn off your WiFi connection and turn on your mobile network"
            )
        }

        var transactionId = ""
        do {
            let transactionResponse = try await self.callAuthCodeTransactionAPI(
                phoneNumber: phoneNumber,
                flowType: .SIGNUP
            )
            transactionId = transactionResponse.transactionId

            let authCodeStateRequest = AuthCodeStateRequest(phoneNumber: phoneNumber, transactionId: transactionId, authorizationCodeFlow: .SIGNUP)
            try await self.requestAuthorizationCode(baseUrl: transactionResponse.baseUrl, clientId: transactionResponse.clientId, authCodeStateRequest: authCodeStateRequest)
        } catch {
            return .error(
                title: "Sign up failed",
                description: "Failed to retrieve the authorization code"
            )
        }
        
        do {
            let cognitoClient =
                try AWSCognitoIdentityProvider.CognitoIdentityProviderClient(
                    region: AppConfig.awsRegion
                )

            let input = SignUpInput(
                clientId: AppConfig.cognitoClientId,
                clientMetadata: ["transactionId": transactionId],
                password: "TempPassword123!",
                userAttributes: [
                    CognitoIdentityProviderClientTypes.AttributeType(
                        name: "phone_number",
                        value: phoneNumber
                    )
                ],
                username: phoneNumber,
            )

            let response = try await cognitoClient.signUp(input: input)
            if response.userConfirmed {
                return .ok
            } else {
                return .error(
                    title: "Sign up failed",
                    description: "User not confirmed"
                )
            }
        } catch _
            as UsernameExistsException
        {
            logger.error("User already exists")
            return .error(
                title: "Sign up failed",
                description: "User already exists"
            )
        } catch _
            as InvalidParameterException
        {
            logger.error("Invalid phone number format")
            return .error(
                title: "Sign up failed",
                description: "Invalid phone number format"
            )
        } catch _
            as TooManyRequestsException
        {
            logger.error("Rate limit exceeded")
            return .error(
                title: "Sign up failed",
                description: "Rate limit exceeded"
            )
        } catch {
            logger.error("Failed to sign up the user")
            return .error(
                title: "Sign up failed",
                description: "Failed to sign up the user"
            )
        }
    }
    
    func callAuthCodeTransactionAPI(phoneNumber: String, flowType: AuthorizationCodeFlow) async throws -> AuthCodeTransactionResponse {
        let request = AuthCodeTransactionRequest(phoneNumber: phoneNumber, flowType: flowType)
        let url = URL(
            string:
                "\(AppConfig.authorizationCodeBaseUrl)authorizationcodetransactions"
        )!

        var urlRequest = URLRequest(url: url)
        urlRequest.timeoutInterval = 60
        urlRequest.httpMethod = "POST"
        urlRequest.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (data, response) = try await URLSession.shared.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse,
            httpResponse.statusCode == 201
        else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            throw NSError(
                domain: "APIError",
                code: statusCode,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "API call failed with status \(statusCode)"
                ]
            )
        }

        let authCodeTransactionResponse = try JSONDecoder().decode(
            AuthCodeTransactionResponse.self,
            from: data
        )

        return authCodeTransactionResponse
    }

    func requestAuthorizationCode(baseUrl: String, clientId: String, authCodeStateRequest: AuthCodeStateRequest)
        async throws
    {
        let stateData = try JSONEncoder().encode(authCodeStateRequest)
        let encodedState = stateData.base64EncodedString()

        let callback = "\(AppConfig.authorizationCodeBaseUrl)authorizationcodecallback"
        
        let scope = switch (authCodeStateRequest.authorizationCodeFlow) {
            case .SIGNIN, .SIGNUP, .RIDE_SHARING:
                "dpv:FraudPreventionAndDetection#number-verification-verify-read"
            case .USER_REGISTRATION:
                "dpv:FraudPreventionAndDetection#kyc-match:match"
        }

        let authUrl = "\(baseUrl)/authorize"
            + "?response_type=code" + "&client_id=\(clientId)"
            + "&scope=\(scope.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)"
            + "&redirect_uri=\(callback.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!)"
            + "&state=\(encodedState)"

        var urlRequest = URLRequest(url: URL(string: authUrl)!)
        urlRequest.setValue("application/json", forHTTPHeaderField: "accept")
        urlRequest.timeoutInterval = 60
        
        let (_, response) = try await URLSession.shared.data(for: urlRequest)

        if let httpResponse = response as? HTTPURLResponse,
            let location = httpResponse.value(forHTTPHeaderField: "Location")
        {

            let contentType =
                httpResponse.value(forHTTPHeaderField: "Content-Type") ?? ""

            if contentType.contains("text/html") {
                await MainActor.run {
                    UIApplication.shared.open(URL(string: location)!)
                }
            } else {
                var redirectRequest = URLRequest(url: URL(string: location)!)
                redirectRequest.timeoutInterval = 60
                _ = try await URLSession.shared.data(for: redirectRequest)
            }
        }
    }
}

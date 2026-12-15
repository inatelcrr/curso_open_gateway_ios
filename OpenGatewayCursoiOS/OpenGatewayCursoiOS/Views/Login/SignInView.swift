//
//  SignInView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 16/09/25.
//

import SwiftUI

struct SignInView: View {

    @State private var phoneNumber = ""
    @State private var isValid = false
    
    @State private var isShowingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    
    @State private var signInDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""
    @State private var noMobileConnection = false
    
    @Environment(AuthenticationManager.self) private var authenticationManager
        
    var body: some View {
        VStack {
            VStack(spacing: 20) {
                Text("Sign In")
                    .font(.title)
                
                TextField("Número do telefone", text: $phoneNumber)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.phonePad)
                    .onChange(of: phoneNumber) { _, newValue in
                        isValid = isValidPhoneNumber(newValue)
                    }
                
                Button("Entrar") {
                    Task {
                        progressViewTitle = "Processando..."
                        isShowingProgressView = true
                        signInDisabled = true
                        noMobileConnection = false
                        let userRegisteredResult = await authenticationManager.isUserRegistered(phoneNumber: phoneNumber)
                        switch userRegisteredResult {
                            case .yes:
                                await signIn()
                            case .no:
                                await signUp()
                            case _:
                                alertTitle = "Erro"
                                alertMessage = "Erro desconhecido."
                                isShowingAlert = true
                        }
                        isShowingProgressView = false
                        signInDisabled = false
                        noMobileConnection = false
                    }
                }
                .disabled(!isValid || signInDisabled)
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity)
            .alert(isPresented: $isShowingAlert) {
                if noMobileConnection {
                    return Alert(
                        title: Text(alertTitle),
                        message: Text(buildOpenSettingsMessage(alertMessage: alertMessage)),
                        primaryButton: .default(Text("Vá para configurações")) {
                            openAppSettings()
                        },
                        secondaryButton: .cancel()
                    )
                } else {
                    return Alert(
                        title: Text(alertTitle),
                        message: Text(alertMessage),
                        dismissButton: .default(Text("OK"))
                    )
                }
            }
            .padding()
        }
        .overlay {
            if isShowingProgressView {
                ProgressViewTitleSpinner(
                    progressViewTitle: progressViewTitle
                )
            }
        }
    }
    
    private func isValidPhoneNumber(_ number: String) -> Bool {
        let pattern = #"^\+\d{1,3}\d{8,14}$"#
        return number.range(of: pattern, options: .regularExpression) != nil
    }
    
    private func signIn() async {
        let signInResult = await authenticationManager.signIn(
            phoneNumber: phoneNumber
        )
        switch signInResult {
        case .error(let title, let description):
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        case .ok:
            phoneNumber = ""
            isShowingAlert = false
        case .noMobileConnection(let title, let description):
            noMobileConnection = true
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        case _:
            alertTitle = "Erro"
            alertMessage = "Erro desconhecido."
            isShowingAlert = true
        }
    }
    
    private func signUp() async {
        let signUpResult = await authenticationManager.signUp(
            phoneNumber: phoneNumber
        )
        switch signUpResult {
        case .error(let title, let description):
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        case .ok:
            await signIn()
        case .noMobileConnection(let title, let description):
            noMobileConnection = true
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        case _:
            alertTitle = "Erro"
            alertMessage = "Erro desconhecido."
            isShowingAlert = true
        }
    }
}

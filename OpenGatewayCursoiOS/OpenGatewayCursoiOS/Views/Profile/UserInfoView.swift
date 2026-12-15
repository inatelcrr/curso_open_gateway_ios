//
//  UserInfoView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import SwiftUI
struct UserInfoView: View {
    @Environment(UserPhoneInfoManager.self) private var userPhoneInfoManager
           
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""

    var body: some View {
        NavigationView {
            List {
                Section {
                    InfoRow("Telefone", userPhoneInfoManager.userPhoneInfo.phoneNumber)
                }
                
                Section("Status") {
                    InfoRow("Escopo", userPhoneInfoManager.userPhoneInfo.grantedScope == .READ_WRITE ? "Leitura e escrita" : "Leitura")
                }
                
                Section("Open Gateway") {
                    if let numberVerificationValid = userPhoneInfoManager.userPhoneInfo.isNumberVerificationValid {
                        InfoRow("Verificação de número válido", numberVerificationValid ? "Sim" : "Não")
                    }
                    if let simSwapValid = userPhoneInfoManager.userPhoneInfo.isSimSwapValid {
                        InfoRow("Troca de SIM válida", simSwapValid ? "Sim" : "Não")
                    }
                    if let simSwapChange = userPhoneInfoManager.userPhoneInfo.latestSimSwapChange {
                        InfoRow("Última troca de cartão SIM", formatDate(simSwapChange))
                    }
                    if let deviceSwapValid = userPhoneInfoManager.userPhoneInfo.isDeviceSwapValid {
                        InfoRow("Troca de dispositivo válida", deviceSwapValid ? "Sim" : "Não")
                    }
                    if let deviceSwap = userPhoneInfoManager.userPhoneInfo.latestDeviceSwap {
                        InfoRow("Última troca de dispositivo", formatDate(deviceSwap))
                    }
                    if let verification = userPhoneInfoManager.userPhoneInfo.latestOpenGatewayVerification {
                        InfoRow("Última verificação", formatDate(verification))
                    }
                }
                
                Section {
                    InfoRow("Criado em", formatDate(userPhoneInfoManager.userPhoneInfo.createdAt))
                }
            }
            .navigationTitle("Informações")
        }
        .overlay {
            if isShowingProgressView {
                ProgressViewTitleSpinner(
                    progressViewTitle: progressViewTitle
                )
            }
        }
        .onAppear {
            Task {
                progressViewTitle = "Buscando informações..."
                isShowingProgressView = true
                let _ = await userPhoneInfoManager.fetchUserPhoneInfo()
                progressViewTitle = ""
                isShowingProgressView = false
            }
        }
    }
}

func InfoRow(_ label: String, _ value: String) -> some View {
    HStack {
        Text(label)
        Spacer()
        Text(value)
            .foregroundColor(.secondary)
    }
}

func formatDate(_ timestamp: Double) -> String {
    let date = Date(timeIntervalSince1970: timestamp / 1000)
    return DateFormatter.localizedString(from: date, dateStyle: .medium, timeStyle: .short)
}

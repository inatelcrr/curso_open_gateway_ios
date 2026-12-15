//
//  UserRegistrationView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 14/11/25.
//

import SwiftUI

struct UserRegistrationView: View {
    @Environment(KycMatchManager.self) private var kycMatchManager
    @State private var editableKycMatchFields = EditableKycMatchFields()
    
    @State private var isShowingAlert = false
    @State private var alertMessage = ""
    @State private var alertTitle = ""
    @State private var noMobileConnection = false

    @State private var validateDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""
        
    var body: some View {
        NavigationView {
            Form {
                Section("Informações pessoais") {
                    KycFieldRow(title: "Nome completo", data: kycMatchManager.kycMatchModel.name, content: $editableKycMatchFields.name)
                    KycFieldRow(title: "Documento", data: kycMatchManager.kycMatchModel.idDocument, content: $editableKycMatchFields.idDocument)
                    KycFieldRow(title: "Email", data: kycMatchManager.kycMatchModel.email, content: $editableKycMatchFields.email)
                }
                
                Section("Endereço") {
                    KycFieldRow(title: "Rua", data: kycMatchManager.kycMatchModel.streetName, content: $editableKycMatchFields.streetName)
                    KycFieldRow(title: "Número", data: kycMatchManager.kycMatchModel.streetNumber, content: $editableKycMatchFields.streetNumber)
                }
                
               
                Section {
                    InfoRow("Validado em", kycMatchManager.kycMatchModel.validatedAt > 0 ? formatDate(kycMatchManager.kycMatchModel.validatedAt) : "Nunca")
                }

                Section {
                    Button("Validar") {
                        Task {
                            validateDisabled = true
                            progressViewTitle = "Validando seus registros"
                            isShowingProgressView = true
                            noMobileConnection = false
                            let result = await validateKycMatch()
                            isShowingProgressView = false
                            validateDisabled = false
                            progressViewTitle = ""
                            switch result {
                                case .error(let title, let description):
                                    alertTitle = title
                                    alertMessage = description
                                    isShowingAlert = true
                                case .ok:
                                    alertTitle = "Validação completa"
                                    alertMessage = "Suas informações pessoais foram validadas no cadastro da operadora."
                                    isShowingAlert = true
                                case .noMobileConnection(let title, let description):
                                    noMobileConnection = true
                                    alertTitle = title
                                    alertMessage = description
                                    isShowingAlert = true
                                case _:
                                    alertTitle = "Error"
                                    alertMessage = "Erro desconhecido."
                                    isShowingAlert = true
                                    return
                            }
                        }
                    }
                    .disabled(validateDisabled)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Registro do usuário")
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
                    if let kycMatchModel = await kycMatchManager.fetchKycMatch() {
                        editableKycMatchFields = EditableKycMatchFields(
                            name: kycMatchModel.name.content,
                            email: kycMatchModel.email.content,
                            streetName: kycMatchModel.streetName.content,
                            streetNumber: kycMatchModel.streetNumber.content
                        )
                    }
                    progressViewTitle = ""
                    isShowingProgressView = false
                }
            }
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
        }
    }
    
    private func validateKycMatch() async -> KycMatchOperationResult {
        return await kycMatchManager.validateKycMatch(editableKycMatchFields: editableKycMatchFields)
    }
}

struct KycFieldRow: View {
    let title: String
    var data: KycMatchDataValidationModel
    @Binding var content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text("Score: \(data.matchScore)%")
                    .foregroundColor(data.match ? .green : .red)
                    .font(.caption)
            }
            
            TextField("Digite \(title.lowercased())", text: $content)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            HStack(spacing: 16) {
                StatusIndicator(title: "Match", isOn: data.match, color: .green)
                StatusIndicator(title: "Aprovado", isOn: data.isApproved, color: .blue)
                StatusIndicator(title: "Verificado", isOn: data.isChecked, color: .orange)
                StatusIndicator(title: "Disponível", isOn: data.isAvailable, color: .purple)
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusIndicator: View {
    let title: String
    let isOn: Bool
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isOn ? color : .gray)
                .font(.caption)
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

struct EditableKycMatchFields {
    var name = ""
    var idDocument = ""
    var email = ""
    var streetName = ""
    var streetNumber = ""
}

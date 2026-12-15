//
//  ProfileView.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 10/11/25.
//

import SwiftUI

struct ProfileView: View {
    @State private var signOutDisabled = false
    @State private var isShowingProgressView = false
    @State private var progressViewTitle = ""

    var body: some View {
        NavigationView {
            List {
                Section {
                    NavigationLink(destination: UserInfoView()) {
                        Text("Informações do usuário")
                    }
                }

                Section {
                    NavigationLink(destination: UserRegistrationView()) {
                        Text("Cadastro do usuário")
                    }
                }
                
                Section {
                    Button("Sair") {
                        Task {
                            signOutDisabled = true
                            progressViewTitle = "Aguarde..."
                            isShowingProgressView = true
                            let _ = try! await AuthenticationManager.shared.signOut()
                            isShowingProgressView = false
                            signOutDisabled = false
                        }
                    }
                    .disabled(signOutDisabled)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Perfil")
            .overlay {
                if isShowingProgressView {
                    ProgressViewTitleSpinner(
                        progressViewTitle: progressViewTitle
                    )
                }
            }
        }
    }
    
    private func InfoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}

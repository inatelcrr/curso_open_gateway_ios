//
//  Home.swift
//  OpenGatewayCursoiOS
//
//  Created by Paulo Siécola on 16/06/26.
//

import SwiftUI

struct HomeView: View {
    @Environment(AuthenticationManager.self) private var authenticationManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    Text("Bem-vindo ao Open Gateway Carona Compartilhada!")
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)

                    if !authenticationManager.phoneNumber.isEmpty {
                        Text("Autenticado com: \(authenticationManager.phoneNumber)")
                            .font(.body)
                            .foregroundColor(.accentColor)
                            .padding(.top, 8)
                    }

                    Text("Este aplicativo é uma demonstração de como as APIs do Open Gateway podem ser integradas em um ecossistema de caronas para validar identidades, prevenir fraudes e proteger motoristas e passageiros.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .padding(.top, 24)

                    Text("Ações Disponíveis:")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 32)

                    VStack(spacing: 12) {
                        NavigationLink(destination: UserInfoView()) {
                            HomeActionCard(
                                title: "Informações do Usuário",
                                description: "Veja as suas informações validadas pelas APIs do Open Gateway durante o processo de signin"
                            )
                        }

                        NavigationLink(destination: UserRegistrationView()) {
                            HomeActionCard(
                                title: "Registro de Usuário",
                                description: "Valide seus dados cadastrais utilizando a API KYC Match do Open Gateway, diretamente com sua operadora."
                            )
                        }

                        NavigationLink(destination: RideView()) {
                            HomeActionCard(
                                title: "Carona",
                                description: "Visualize as caronas disponíveis e faça verificações de segurança em tempo real."
                            )
                        }
                    }
                    .padding(.top, 16)
                }
                .padding(16)
            }
        }
    }
}

private struct HomeActionCard: View {
    let title: String
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
                .fontWeight(.bold)
            Text(description)
                .font(.caption)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
        )
        .foregroundColor(.primary)
    }
}

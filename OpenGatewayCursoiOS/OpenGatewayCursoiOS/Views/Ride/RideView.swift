//
//  RideView.swift
//  OpenGatewayCursoiOS
//
//  Created by Paulo Siécola on 16/06/26.
//

import SwiftUI

struct RideView: View {
    @Environment(RideManager.self) private var rideManager

    @State private var isLoading = true
    @State private var selectedRide: RideSharingApiDto? = nil

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                } else if rideManager.rides.isEmpty {
                    Text("Não há nenhuma carona disponível.")
                        .foregroundColor(.secondary)
                } else {
                    List(rideManager.rides, id: \.id) { ride in
                        NavigationLink(destination: RideDetailView(ride: ride)) {
                            RideCardView(ride: ride)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Caronas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await loadRides() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task { await loadRides() }
        }
    }

    private func loadRides() async {
        isLoading = true
        let _ = await rideManager.fetchRides()
        isLoading = false
    }
}

private struct RideCardView: View {
    let ride: RideSharingApiDto

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(ride.car)
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
            }
            Text("ID: \(ride.id)")
                .font(.caption2)
                .foregroundColor(.secondary)

            Divider()

            Label(ride.origin, systemImage: "location.fill")
                .font(.subheadline)
                .foregroundColor(.primary)
            Label(ride.destination, systemImage: "flag.fill")
                .font(.subheadline)
                .foregroundColor(.primary)

            Label("\(ride.driver) (\(ride.driverPhoneNumber))", systemImage: "person.fill")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct RideDetailView: View {
    @Environment(RideManager.self) private var rideManager
    let ride: RideSharingApiDto

    @State private var isLoading = false
    @State private var rideSharingResponse: RideSharingResponse? = nil
    @State private var isShowingAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var noMobileConnection = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                rideInfoCard
                
                Button {
                    Task {
                        await verifyRide()
                    }
                } label: {
                    Text("Verificar carona")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)

                if isLoading {
                    ProgressView()
                }

                if let response = rideSharingResponse {
                    if let pv = response.passengerVerifications {
                        passengerCard(pv)
                    }
                    if let dv = response.driverVerifications {
                        driverCard(dv)
                    }
                    if response.errorStatus != .NONE {
                        errorStatusCard(response.errorStatus)
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle("Detalhes da carona")
        .alert(isPresented: $isShowingAlert) {
            if noMobileConnection {
                Alert(
                    title: Text(alertTitle),
                    message: Text(alertMessage + "\n\nVá para Ajustes para alterar."),
                    primaryButton: .default(Text("Vá para configurações")) { openAppSettings() },
                    secondaryButton: .cancel()
                )
            } else {
                Alert(title: Text(alertTitle), message: Text(alertMessage), dismissButton: .default(Text("OK")))
            }
        }
    }

    private var rideInfoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Detalhes da carona")
                .font(.title3)
                .fontWeight(.bold)
            Divider()
            Text("Carro: \(ride.car)")
            Text("Motorista: \(ride.driver)")
                .font(.subheadline)
            Text("Telefone do motorista: \(ride.driverPhoneNumber)")
                .font(.subheadline)
            Text("Origem: \(ride.origin)")
                .font(.subheadline)
            Text("Destino: \(ride.destination)")
                .font(.subheadline)
            Text("ID: \(ride.id)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    private func passengerCard(_ v: PassengerVerifications) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Verificações do passageiro")
                .font(.headline)
            Text("Número de telefone verificado: \(v.phoneNumberVerified.yesNo)")
            Text("Data de troca de cartão SIM válida: \(v.simSwapValid.yesNo)")
            Text("Data de troca de cartão SIM de dispositivo válida: \(v.deviceSwapValid.yesNo)")
            Text("Registro do passageiro válido: \(v.userRegistrationValid.yesNo)")
            Text("Autorizado a solicitar a carona: \(v.approved.yesNo)")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }

    private func driverCard(_ v: DriverVerifications) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Verificações do motorista")
                .font(.headline)
            Text("Trocou de cartão SIM recentemente: \(v.simSwaped.yesNo)")
            Text("Ligação em progresso: \(v.callInProgress.yesNo)")
            Text("É uma linha antiga: \(v.kycTenureValid.yesNo)")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }

    private func errorStatusCard(_ status: RideSharingErrorStatus) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Status de erro")
                .font(.headline)
                .foregroundColor(.red)
            Text("Erro: \(status.displayText)")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }

    private func verifyRide() async {
        isLoading = true
        noMobileConnection = false
        let result = await rideManager.takeRide(rideId: ride.id)
        isLoading = false

        switch result {
        case .completed(let response):
            rideSharingResponse = response
        case .tooManyRequests:
            break
        case .error(let title, let description):
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        case .noMobileConnection(let title, let description):
            noMobileConnection = true
            alertTitle = title
            alertMessage = description
            isShowingAlert = true
        }
    }
}

private extension Optional where Wrapped == Bool {
    var yesNo: String {
        switch self {
        case true: "Sim"
        case false: "Não"
        case nil: "Indefinido"
        }
    }
}

private extension RideSharingErrorStatus {
    var displayText: String {
        switch self {
        case .NONE: "Nenhum"
        case .TRANSACTION_NOT_FOUND: "Transação não encontrada"
        case .WRONG_FLOW_TYPE: "Fluxo errado"
        case .WRONG_PHONE_NUMBER: "Telefone errado"
        case .NO_AUTHORIZATION_CODE: "Sem código de autorização do Open Gateway"
        case .RIDE_NOT_FOUND: "Carona não encontrada"
        case .PASSENGER_REGISTRATION_NOT_FOUND: "Registro de passageiro não encontrado"
        case .PASSENGER_NAME_NOT_MATCH: "Nome do passageiro não confere"
        case .PASSENGER_DOCUMENT_NOT_MATCH: "Documento do passageiro não confere"
        case .PASSENGER_VERIFICATIONS_FAILED: "Falha nas verificações do passageiro"
        }
    }
}

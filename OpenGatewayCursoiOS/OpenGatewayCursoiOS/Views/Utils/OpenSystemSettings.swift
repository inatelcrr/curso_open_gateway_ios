//
//  OpenSystemSettings.swift
//  CognitoPhoneNumberAuth
//
//  Created by Paulo Siécola on 17/11/25.
//

import Foundation
import SwiftUI

func openAppSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
    }
}

func buildOpenSettingsMessage(alertMessage: String) -> String {
    return """
    \(alertMessage)
    
    Para executar essa operação, por favor habilite somente a conexão de dados móveis no qual este número de telefone pertence. Você também precisa desligar a conexão WiFi. 
    
    Por favor, abra as configurações do seu aparelho e:
    - Habilite a conexão de dados móveis
    - Desabilite a conexão WiFi
    """
}

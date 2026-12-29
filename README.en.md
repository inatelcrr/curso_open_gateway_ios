# Application for iOS, developed during the Open Gateway training course

🇧🇷 [Leia em português](README.md)

iOS demo app for the **Open Gateway** (CAMARA) network APIs. It signs users in by phone number through AWS Cognito, validates identity data with KYC Match, reads phone information and runs a simulated ride-sharing flow protected by Open Gateway APIs.

· Developed by xGMobile - EMBRAPII Inatel Competence Center in 5G and 6G Networks.

📖 Do you want to know more about Open Gateway? Discover our **online training courses**:
- [Training in Open Gateway - Android](https://online.inatel.br/curso/capacitacao-em-open-gateway-android/)
- [Training in Open Gateway - iOS](https://online.inatel.br/curso/capacitacao-em-open-gateway-ios/)

· Tags: Open Gateway, iOS, Swift, SwiftUI, Observable, SwiftData, Keychain, URLSession, AWS Cognito

## Requirements

| Item | Version |
|---|---|
| macOS | Version that supports the Xcode below |
| Xcode | Recent release with Swift Package Manager |
| Device | Physical iPhone with a SIM card from a supported carrier and mobile data on |
| Backend | Access to the course backend (Cognito app client and API Gateway hosts) |

Simulators and Wi-Fi do not work for the Open Gateway flows: requests must go through the cellular network.

## Installation

1. Clone the repository and open the project in Xcode.

   ```bash
   git clone <repository-url>
   cd curso_open_gateway_ios
   open OpenGatewayCursoiOS/OpenGatewayCursoiOS.xcodeproj
   ```

2. Wait for Xcode to resolve the Swift packages (AWS SDK for Swift, JWTDecode).

3. Fill in your environment values in `OpenGatewayCursoiOS/OpenGatewayCursoiOS/Services/ConfigurationManager.swift`:

   ```swift
   struct AppConfig {
       static let awsRegion = "<aws-region>"
       static let cognitoClientId = "<COGNITO_APP_CLIENT_ID>"
       static let mobileBaseUrl = "https://<MOBILE_API_HOST>/dev/"
       static let authorizationCodeBaseUrl = "https://<AUTHORIZATION_CODE_API_HOST>/dev/"
   }
   ```

4. Replace the placeholder hosts `<MOBILE_API_HOST>` and `<AUTHORIZATION_CODE_API_HOST>` in `OpenGatewayCursoiOS/OpenGatewayCursoiOS/Info.plist` (App Transport Security exceptions) with the same hosts.

5. In **Signing & Capabilities**, select your own Team and, if needed, change the bundle identifier.

6. Connect the iPhone, turn off Wi-Fi, keep mobile data on, select the device and press **Run** (⌘R).

## Project structure

```
OpenGatewayCursoiOS/OpenGatewayCursoiOS/
├── OpenGatewayCursoiOSApp.swift   App entry point
├── ContentView.swift
├── Services/                      Configuration, authentication, network, Keychain, KYC, phone info, ride
└── Views/                         Launch, Login, Home, Profile, Ride, Navigation, Utils
```

## Security notes

- Never commit real client IDs, API hosts, tokens or signing data. Keep them out of the repository.
- Tokens are stored in the iOS Keychain.
- `xcuserdata` and `*.xcuserstate` are git-ignored.

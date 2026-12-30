# Aplicação para iOS, desenvolvido durante o curso de capacitação em Open Gateway

🇺🇸 [Read in English](README.en.md)

Esse projeto é criado durante o curso de capacitação em Open Gateway, que pode ser conhecido nos links a seguir. O projeto em si é um aplicativo iOS que utiliza as API do **Open Gateway** (CAMARA). Ele autentica o usuário pelo número de telefone com AWS Cognito e o fluxo de authorization code do Open Gateway, valida dados de identidade com KYC Match e executa um fluxo simulado de carona compartilhada. Para que ele funcione, é necessário o projeto de [backend](https://github.com/inatelcrr/curso_open_gateway_backend), que deve ser hospedado na AWS.

· Desenvolvido pelo xGMobile - Centro de Competência EMBRAPII Inatel em Redes 5G e 6G.

📖 Deseja conhecer mais sobre Open Gateway? Conheça nossos **cursos de capacitação online**:
- [Capacitação em Open Gateway - Android](https://online.inatel.br/curso/capacitacao-em-open-gateway-android/)
- [Capacitação em Open Gateway - iOS](https://online.inatel.br/curso/capacitacao-em-open-gateway-ios/)

Conheça também o projeto para Android, que se encontra no seguinte repositório:
- [Aplicativo Android](https://github.com/inatelcrr/curso_open_gateway_android)

· Tags: Open Gateway, iOS, Swift, SwiftUI, Observable, SwiftData, Keychain, URLSession, AWS Cognito

## Requisitos

| Item | Versão |
|---|---|
| macOS | Versão compatível com o Xcode abaixo |
| Xcode | Versão recente com Swift Package Manager |
| Dispositivo | iPhone físico com chip de uma operadora compatível e dados móveis ativos |
| Backend | Acesso ao backend do curso (app client do Cognito e hosts do API Gateway) |

Simuladores e Wi-Fi não funcionam nos fluxos do Open Gateway: as requisições precisam sair pela rede celular.

## Instalação

1. Clone o repositório e abra o projeto no Xcode.

   ```bash
   git clone <url-do-repositorio>
   cd curso_open_gateway_ios
   open OpenGatewayCursoiOS/OpenGatewayCursoiOS.xcodeproj
   ```

2. Aguarde o Xcode resolver os pacotes Swift (AWS SDK for Swift, JWTDecode).

3. Preencha os valores do seu ambiente em `OpenGatewayCursoiOS/OpenGatewayCursoiOS/Services/ConfigurationManager.swift`:

   ```swift
   struct AppConfig {
       static let awsRegion = "<regiao-aws>"
       static let cognitoClientId = "<COGNITO_APP_CLIENT_ID>"
       static let mobileBaseUrl = "https://<MOBILE_API_HOST>/dev/"
       static let authorizationCodeBaseUrl = "https://<AUTHORIZATION_CODE_API_HOST>/dev/"
   }
   ```

4. Troque os hosts `<MOBILE_API_HOST>` e `<AUTHORIZATION_CODE_API_HOST>` em `OpenGatewayCursoiOS/OpenGatewayCursoiOS/Info.plist` (exceções do App Transport Security) pelos mesmos hosts.

5. Em **Signing & Capabilities**, selecione seu próprio Team e, se necessário, altere o bundle identifier.

6. Conecte o iPhone, desligue o Wi-Fi, mantenha os dados móveis ligados, selecione o dispositivo e clique em **Run** (⌘R).

## Estrutura do projeto

```
OpenGatewayCursoiOS/OpenGatewayCursoiOS/
├── OpenGatewayCursoiOSApp.swift   Ponto de entrada do app
├── ContentView.swift
├── Services/                      Configuração, autenticação, rede, Keychain, KYC, telefone, carona
└── Views/                         Launch, Login, Home, Profile, Ride, Navigation, Utils
```

## Notas de segurança

- Nunca versione client IDs, hosts de API, tokens ou dados de assinatura reais.
- Os tokens ficam no Keychain do iOS.
- `xcuserdata` e `*.xcuserstate` estão no `.gitignore`.

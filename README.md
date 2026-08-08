# Kioku

Kioku é um aplicativo iOS de repetição espaçada para criar baralhos, revisar cartões e acompanhar a evolução de cada memória ao longo do tempo.

O projeto foi desenvolvido como peça de portfólio, com foco em experiência nativa, arquitetura sustentável, concorrência segura e código testável. A interface se inspira em produtos da Apple, utiliza componentes do SwiftUI e adota o Liquid Glass do iOS 26 sem abrir mão de acessibilidade ou clareza.

## Funcionalidades

- Criação, edição e exclusão de baralhos e cartões.
- Sessões de revisão com as avaliações **Novamente**, **Difícil**, **Bom** e **Fácil**.
- Agendamento adaptativo com o algoritmo FSRS.
- Reapresentação automática de cartões em aprendizado e reaprendizado.
- Prévia do intervalo resultante antes de confirmar uma resposta.
- Histórico completo de revisões, incluindo transições de estado, estabilidade e dificuldade.
- Text-to-Speech da frente do cartão, com idioma configurável por baralho.
- Persistência local com SwiftData.
- Onboarding apresentado somente na primeira execução.
- Interface localizada em inglês e português brasileiro.

## Experiência

Kioku foi pensado para se comportar como um aplicativo nativo do ecossistema Apple:

- SwiftUI e SF Symbols em toda a interface.
- Liquid Glass nos controles apropriados do iOS 26.
- Dynamic Type e layouts adaptáveis para textos longos.
- Identificadores, labels e hints para tecnologias assistivas.
- Respeito à preferência **Reduzir Movimento**.
- Feedback háptico durante a revelação e conclusão das revisões.
- Estados explícitos de carregamento, conteúdo vazio, espera, erro e conclusão.

## Arquitetura

O projeto utiliza uma arquitetura em camadas inspirada em Ports and Adapters. As regras de negócio permanecem independentes de SwiftUI, SwiftData, AVFoundation e da implementação do FSRS.

```mermaid
flowchart TB
    View["SwiftUI Views"] --> ViewModel["Observable View Models"]
    ViewModel --> UseCase["Application Use Cases"]
    UseCase --> Domain["Domain Entities and Rules"]
    UseCase --> Port["Application Ports"]
    Infrastructure["SwiftData · FSRS · AVFoundation"] -. "implements" .-> Port
    Container["AppContainer — Composition Root"] --> ViewModel
    Container --> UseCase
    Container --> Infrastructure
```

### Camadas

- **Domain** — entidades, estados de aprendizado, avaliações e regras sem dependências de frameworks de interface ou persistência.
- **Application** — casos de uso, contratos de repositório, construção da fila e ciclo de vida da sessão de estudo.
- **Infrastructure** — adapters para SwiftData, FSRS, relógio do sistema, geração de UUID e síntese de voz.
- **Features** — telas SwiftUI e View Models organizados por funcionalidade.
- **App** — composition root responsável por construir e injetar as dependências.

## Decisões técnicas relevantes

### FSRS atrás de uma abstração

A biblioteca [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs) é acessada por meio do protocolo `SchedulingEngine`. Mappers traduzem os tipos do domínio para os tipos da biblioteca, evitando que detalhes externos se espalhem pelos casos de uso ou pela interface.

A configuração atual utiliza retenção desejada de 90% e intervalo máximo de 36.500 dias.

### Persistência transacional

Uma revisão altera o agendamento do cartão e cria um registro histórico. `ReviewTransaction` trata essas duas gravações como uma única operação: em caso de falha, o `ModelContext` executa rollback e evita estados parcialmente persistidos.

A exclusão de cartões e baralhos também remove seus históricos associados, impedindo registros órfãos.

### Sessão de estudo isolada

`StudySession` é um `actor` responsável pelas filas pronta e agendada. Cartões em aprendizado podem voltar à sessão quando chegam ao vencimento, enquanto um tracker dedicado impede duas revisões concorrentes do mesmo cartão.

Dependências temporais e geração de identificadores são injetadas. Isso torna cenários relacionados a intervalos, ordenação e concorrência determinísticos nos testes.

### Previews sem acesso direto à persistência

Os previews utilizam factories, fixtures e implementações em memória. As telas recebem os mesmos casos de uso usados em produção, preservando os limites da arquitetura também durante o desenvolvimento visual.

## Tecnologias

- Swift 5
- SwiftUI
- Observation
- Swift Concurrency
- SwiftData
- AVFoundation
- Swift Testing
- Swift Package Manager
- FSRS v6 por meio de `swift-fsrs`
- iOS 26 e Liquid Glass

## Testes

A suíte atual possui **186 testes distribuídos em 34 suítes**. Ela cobre:

- Entidades e regras do domínio.
- Casos de uso e validações.
- Construção e evolução da sessão de estudo.
- Integração e mapeamento do FSRS.
- Repositórios e transações SwiftData em memória.
- View Models e seus estados de apresentação.
- Síntese de voz por meio de test doubles.

Relógios fixos, UUIDs determinísticos e repositórios em memória mantêm os testes rápidos e independentes.

Para executar a suíte pela linha de comando:

```bash
xcodebuild \
  -project Kioku.xcodeproj \
  -scheme Kioku \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  test
```

O destino pode ser substituído por qualquer simulador compatível instalado.

## Como executar

### Requisitos

- macOS com Xcode 26.6 ou mais recente.
- Simulator com iOS 26.5 ou mais recente.

### Passos

1. Abra `Kioku.xcodeproj` no Xcode.
2. Aguarde o Swift Package Manager resolver a dependência `swift-fsrs`.
3. Selecione um simulador compatível.
4. Execute o scheme `Kioku` com `⌘R`.

O aplicativo não exige conta, backend, API key ou configuração externa.

## Estrutura do projeto

```text
Kioku/
├── App/                # Inicialização e injeção de dependências
├── Domain/             # Entidades e regras de negócio
├── Application/        # Casos de uso, ports e sessão de estudo
├── Infrastructure/     # SwiftData, FSRS, TTS, relógio e UUID
├── Features/           # Views e View Models por funcionalidade
└── Support/Previews/   # Fixtures e dependências para previews

KiokuTests/
├── DomainTests/
├── ApplicationTests/
├── InfrastructureTests/
├── FeatureTests/
└── TestSupport/
```

## Escopo

Kioku não foi planejado como um produto pronto para publicação. O escopo privilegia uma implementação local completa e demonstrável, adequada para discutir arquitetura, domínio, testes, persistência e design de interface em uma entrevista técnica.

Por essa razão, funcionalidades como autenticação, sincronização em nuvem, compartilhamento e telemetria foram deixadas de fora intencionalmente. Elas adicionariam infraestrutura significativa sem contribuir para os objetivos centrais desta versão.

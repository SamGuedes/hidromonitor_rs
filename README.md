# HidroMonitor RS

Aplicativo Android desenvolvido em **Flutter/Dart** para monitoramento hidrometeorológico e indicação de risco de enchentes integrado à API pública da **Defesa Civil do Estado do Rio Grande do Sul**.

### Acesso Rápido (Apresentação)
- **Demo ao vivo no navegador (sem instalar nada):** https://samguedes.github.io/hidromonitor_rs/
- **Download do APK Android pronto (v1.0.0):** https://github.com/SamGuedes/hidromonitor_rs/releases/latest

---

## Requisitos Atendidos (Opção 3)

| Código | Requisito | Implementação no App |
| --- | --- | --- |
| **HM-01** | Resumo das estações e estados | Tela inicial (`HomeScreen`) com contadores de Emergência, Alerta, Atenção e Normalidade |
| **HM-02** | Lista e mapa georreferenciado | Abas `Estações` e `Mapa` (OpenStreetMap via `flutter_map`) com marcadores coloridos por severidade |
| **HM-03** | Detalhes de cada estação | `DetalheEstacaoScreen` exibe nível do rio, tendência, chuva (5min a 7 dias), temperatura, sensação térmica, umidade, pressão, vento e radiação solar |
| **HM-04** | Gráficos de séries históricas | Aba `Histórico` (`fl_chart`) com seletor de variável, período, agrupamento, unidades e horário de Brasília |
| **HM-05** | Filtros, busca e favoritas | Busca por texto + filtros por tipo, nível de alerta, região e município + aba `Favoritos` salva localmente |
| **HM-06** | Exibição de limiares | Limiares oficiais de inundação do rio (`0` a `3`) e tabela de limiares de chuva acumulada (`24h`/`48h`/`72h`) |
| **HM-07** | Notificações locais | `NotificacaoService` com alertas para favoritas e botão **Enviar notificação de teste** |
| **HM-08** | Cruzamento rio × precipitação | `IndicadorRiscoWidget` cruza o nível do rio com a chuva acumulada e retorna o maior nível atingido |
| **HM-09** | Última atualização e falhas | Barra de status com data/hora, aviso de leitura atrasada (`> 20 min`), manutenção e serviço indisponível |
| **HM-10** | Tela explicativa e aviso legal | `SobreScreen` documenta fonte, ciclo de 5 min, limiares e caráter não oficial dos alertas |
| **JWT** | Autenticação e credenciais seguras | `AuthService` com armazenamento criptografado (`flutter_secure_storage`) e envio de `Authorization: Bearer <JWT>` via HTTPS |

---

## Limiares de Risco por Chuva Acumulada

| Nível | Condição (qualquer uma verdadeira) |
| --- | --- |
| **NORMAL** | Nenhuma condição atingida |
| **ATENÇÃO** | `mm24 >= 30` ou `mm48 >= 50` ou `mm72 >= 60` |
| **ALERTA** | `mm24 >= 50` ou `mm48 >= 70` ou `mm72 >= 90` |
| **EMERGÊNCIA** | `mm24 >= 80` ou `mm48 >= 100` ou `mm72 >= 120` |

> O sistema retorna sempre o **maior nível atingido** entre o nível de inundação do rio e os acumulados de chuva.

---

## Estrutura do Projeto (simples e modular)

```text
lib/
├── main.dart                                 # Entrada do app, Providers e localização pt-BR
├── core/
│   ├── constants/api_constants.dart          # Endpoint HTTPS e queries GraphQL fixas
│   └── theme/app_theme.dart                  # Identidade visual (Azul Marinho + Laranja Defesa Civil RS)
├── data/
│   ├── models/
│   │   ├── estacao.dart                      # Modelo da estação, cálculo de limiares e cruzamento de risco
│   │   └── historico_ponto.dart              # Modelo de série histórica
│   └── services/
│       ├── auth_service.dart                 # Sessão JWT segura (FlutterSecureStorage)
│       ├── estacao_service.dart              # Consumo HTTPS GraphQL, filtros e auto-refresh (5 min)
│       ├── favoritos_service.dart            # Persistência local de favoritos
│       └── notificacao_service.dart          # Notificações locais + notificação de teste
├── features/
│   ├── home/                                 # Tela inicial e resumo de alertas
│   ├── estacoes/                             # Lista, filtros, detalhes, gráficos e card de risco
│   ├── mapa/                                 # Mapa georreferenciado das estações
│   ├── favoritos/                            # Estações favoritas e disparo de teste
│   └── sobre/                                # Aviso legal, fontes, limiares e configuração JWT
└── shared/widgets/                           # Barra de status e shimmer de carregamento
```

---

## Endpoints Consumidos (HTTPS)

- **URL GraphQL:** `https://redehidrometeorologica.defesacivil.rs.gov.br/graphql`
- **Documentação oficial:** `https://sistemas.defesacivil.rs.gov.br/api-redehidrometeorologica`
- **Consultas utilizadas (texto exato exigido pela API):**
  1. `Tags_data` — retorna as ~130 estações da rede com leituras atualizadas a cada 5 minutos.
  2. `Historic` — retorna a série histórica de uma estação (últimos 3 meses) nos intervalos `MIN_10`, `HOUR_1`, `HOUR_3`, `HOUR_6` e `HOUR_12`.

---

## Permissões Android (`AndroidManifest.xml`)

- `android.permission.INTERNET` — consumo HTTPS da API e carregamento do mapa.
- `android.permission.ACCESS_NETWORK_STATE` — verificação de conectividade.
- `android.permission.POST_NOTIFICATIONS` — exibição de notificações locais no Android 13+.
- `android.permission.VIBRATE` — alerta tátil nas notificações.
- `android:usesCleartextTraffic="false"` — garante comunicação exclusivamente via HTTPS.

---

## Como Executar (Passo a Passo no Windows)

### 1. Pré-requisitos
1. Instale o **Flutter SDK** (versão 3.19+): https://docs.flutter.dev/get-started/install/windows/mobile
2. Instale o **Android Studio** (com Android SDK + Emulador Android) ou conecte um smartphone Android com **Depuração USB** ativada.
3. Confirme no terminal (PowerShell):
   ```powershell
   flutter doctor
   ```

### 2. Clonar o projeto e baixar dependências
Abra o terminal (PowerShell ou Bash):
```powershell
git clone https://github.com/SamGuedes/hidromonitor_rs.git
cd hidromonitor_rs

# Baixa os pacotes
flutter pub get
```

### 3. Executar no emulador ou celular Android
```powershell
# Listar dispositivos conectados / emuladores disponíveis
flutter devices

# Rodar o aplicativo
flutter run
```

### 4. Executar os testes automatizados
```powershell
flutter test
```

### 5. Gerar APK (testes) e AAB (Google Play)
```powershell
# APK pronto para instalar no celular
flutter build apk --release
# Saída: build/app/outputs/flutter-apk/app-release.apk

# App Bundle (AAB) para distribuição Android
flutter build appbundle --release
# Saída: build/app/outputs/bundle/release/app-release.aab
```

> **Nota sobre o aviso legal:** Os dados exibidos são indicativos e não substituem os comunicados oficiais da Defesa Civil do RS.

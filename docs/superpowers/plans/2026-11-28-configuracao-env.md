# Configuração num `.env` e troca da chave do Firebase — plano

## Contexto

O GitHub abriu um alerta de secret scanning (#1, "Google API Key"). A chave `AIza...` está em `lib/firebase_options.dart:56` e em `android/app/google-services.json:31`, as duas desde o primeiro commit. O usuário quer:

- tirar a chave do código;
- juntar toda a configuração do app num `.env`, com a `API_URL` junto;
- revogar a chave antiga e criar uma nova.

O **Firebase Analytics continua**.

## Como fica

Fica um `.env` só na raiz, fora do git. O Flutter o lê com `--dart-define-from-file=.env` e entrega os valores a dois lugares:

- **ao Dart**, por `String.fromEnvironment`. Só a `API_URL` é lida assim, e o `lib/network/api_config.dart` já funciona desse jeito;
- **ao Gradle**, em `-Pdart-defines`, uma lista separada por vírgula de `KEY=valor` em base64. Conferido em `flutter_tools/lib/src/build_info.dart:448` e `:1152`. Com esses valores, o `android/app/build.gradle.kts` cria os **mesmos recursos** que o plugin `google-services` gerava a partir do JSON. O Analytics nativo, o Firebase e o login com Google continuam lendo esses recursos como hoje.

O plugin `com.google.gms.google-services`, o `google-services.json`, o `lib/firebase_options.dart` e o `firebase.json` saem do projeto. O `main.dart` passa a chamar `Firebase.initializeApp()` sem opções, que lê os recursos nativos.

**Por que assim:** é o comportamento de hoje. O app já roda com o app Firebase **`1:642814652841:android:ebdc4a0114acd5d338d4b8`**, o do JSON. O Android cria o app padrão a partir dos recursos, e o `firebase_core` só compara `apiKey` e `storageBucket` com as opções do Dart, sem olhar o `appId` (`firebase_core_platform_interface-8.2.0/.../method_channel_firebase.dart:126`). Já o `google_sign_in_android` lê o `default_web_client_id` dos recursos (`GoogleSignInPlugin.kt:139`). Por isso, o `GoogleSignIn.instance.initialize()` fica igual.

### Arquivo `.env`

| Chave | Valor de hoje | Recurso Android gerado |
|---|---|---|
| `API_URL` | `http://127.0.0.1:8080` | (só Dart) |
| `FIREBASE_API_KEY` | a chave | `google_api_key` e `google_crash_reporting_api_key` |
| `FIREBASE_APP_ID` | `1:642814652841:android:ebdc4a0114acd5d338d4b8` | `google_app_id` |
| `FIREBASE_MESSAGING_SENDER_ID` | `642814652841` | `gcm_defaultSenderId` |
| `FIREBASE_PROJECT_ID` | `planejamento-financeiro-e0a27` | `project_id` |
| `FIREBASE_STORAGE_BUCKET` | `planejamento-financeiro-e0a27.firebasestorage.app` | `google_storage_bucket` |
| `GOOGLE_WEB_CLIENT_ID` | `642814652841-8ujpaeti2oh6t0cii4ucdu3ol3ncgckk.apps.googleusercontent.com` | `default_web_client_id` |

- **Release:** `--dart-define-from-file=.env --dart-define-from-file=.env.release`. O `.env.release` só tem `API_URL=https://...`, e o arquivo que vem depois sobrescreve o anterior (`flutter_command.dart:1379`). Não dependa de um `--dart-define` solto ter prioridade sobre o arquivo, porque isso não foi conferido.
- O `.env.example` fica versionado, com as chaves **vazias**. Nada com cara de `AIza...`, que reabriria o alerta.
- Os valores são de compilação: quem muda o `.env` precisa de um rebuild ou restart completo, não de hot reload.

## Tarefas

**Antes de começar.** O branch atual, `feat/ajustes-exclusao`, tem o `e4d9937` por cima da `main`. Rodar `git log main..HEAD` e decidir com o usuário a base do branch novo, `chore/configuracao-env`. Copiar este plano para `docs/superpowers/plans/2026-11-28-configuracao-env.md`.

- [ ] **1. Teste de deriva primeiro** (`test/env_example_test.dart`). Ele lê o `.env.example` (linhas `KEY=`, sem comentários) e o `android/app/build.gradle.kts`, onde as chaves aparecem como `envObrigatoria("NOME")`. As chaves do exemplo precisam ser exatamente `{'API_URL'}` mais as do Gradle. O teste falha enquanto os dois arquivos não existirem. Depois, criar o `.env.example` com uma linha de comentário por chave, dizendo onde achar o valor no console.
- [ ] **2. Gradle lendo o `.env`.**
  - Em `android/app/build.gradle.kts`:
    - decodificar `project.findProperty("dart-defines")` num `Map<String, String>`;
    - criar `fun envObrigatoria(nome: String): String`. Ela lança `GradleException("Falta $nome no .env. Rode com --dart-define-from-file=.env")` quando o valor vier vazio e a propriedade existir. O Flutter sempre a manda, porque inclui `FLUTTER_VERSION`. Sem a propriedade, que é o caso do `./gradlew lint` avulso, ela só avisa com `logger.warn` e devolve `""`;
    - no `defaultConfig`, um `resValue("string", <recurso>, envObrigatoria(...))` por linha da tabela;
    - `buildFeatures { resValues = true }`, porque no AGP 9.3.1 esse recurso vem desligado por padrão;
    - manter o BOM e o `firebase-analytics`, e tirar só o plugin `google-services` (linhas 3 a 5).
  - Tirar o plugin de `android/settings.gradle.kts:22-24`.
- [ ] **3. Dart e git.**
  - `lib/main.dart`: `await Firebase.initializeApp();`, sem o import do `firebase_options.dart`.
  - Rodar `git rm lib/firebase_options.dart firebase.json android/app/google-services.json`.
  - No `.gitignore`, adicionar `.env`, `.env.*`, `!.env.example` e `android/app/google-services.json`.
  - Criar o `.env` local com os valores da tabela, ainda com a **chave antiga**.
- [ ] **4. `tool/celular.sh instalar`.** Exigir que o `.env` exista, com uma mensagem de erro clara. Usar `--dart-define-from-file=.env`. No `--release`, somar `--dart-define-from-file=.env.release`, que também precisa existir. A variável `API_URL` do script sai: o arquivo é a única fonte.
- [ ] **5. Docs.**
  - `docs/ambiente.md`, nas seções Firebase, rodar local, profile, release e `celular.sh`. Incluir:
    - como montar o `.env` a partir do exemplo;
    - que o `GOOGLE_WEB_CLIENT_ID` precisa ser igual ao `GOOGLE_CLIENT_ID` da API;
    - o aviso de **não** rodar `flutterfire configure`, que recria o JSON e a chave escrita no código;
    - o aviso sobre o rebuild.
  - `docs/dados-e-api.md:51` e `README.md`, nas linhas 20, 28 e 46.
  - `docs/testes.md`: o `flutter drive` passa a precisar de `--dart-define-from-file=.env`, porque o build Android agora exige as chaves.
  - `CLAUDE.md`: atualizar o comando de rodar e incluir uma armadilha nova, "sem `--dart-define-from-file=.env` o build Android falha".
- [ ] **6. Verificação.**
  - `dart format lib test`, `flutter analyze` e `flutter test`, todos verdes. O CI não gera APK, então não precisa do `.env`.
  - `git grep -n "AIza"` não deve achar nada.
  - Gerar o APK de debug e conferir os recursos com `aapt2 dump resources` (ou `apkanalyzer resources`). `google_app_id`, `default_web_client_id` e os outros precisam ter os valores da tabela.
  - Instalar no celular com `ADB_DEVICE=... tool/celular.sh instalar` e conferir login com Google, lista de meses e sair. No `adb logcat`, não pode aparecer "Missing google_app_id" nem "FirebaseApp initialization unsuccessful".
  - Gerar uma vez sem o `.env`, para ver a mensagem de erro do Gradle.
  - **Parar para revisão do usuário antes do commit:** `chore: configuração do app num .env, sem chaves no repositório`.

## Passos do usuário no console (depois do commit acima)

1. No Google Cloud, em *APIs e serviços → Credenciais* do projeto `planejamento-financeiro-e0a27`: **Criar credenciais → Chave de API**.
2. Restringir a chave nova:
   - em **Apps Android**, o pacote `br.com.janilso.planejamentofinanceiro` com o SHA-1 de debug (`30:54:07:F7:31:1F:8E:59:4D:51:C9:F3:1A:91:24:74:93:3D:F0:A1`). Esse SHA-1 também cobre o release, que hoje assina com a chave de debug;
   - nas APIs: **Identity Toolkit API**, **Token Service API**, **Firebase Installations API** e **Google Analytics for Firebase**. Esta última pode aparecer como Firebase Analytics ou "Google Analytics Data". Para não errar, confira na chave antiga quais APIs ela usou nos últimos 30 dias.
3. Colocar a chave nova em `FIREBASE_API_KEY` no `.env`, reinstalar e testar login, lista e sair. No logcat, o Analytics não pode reclamar de chave.
4. Só então **apagar** a chave antiga (`AIza...`) em Credenciais.
5. No GitHub, fechar o alerta #1 como **Revoked**. O histórico do git não precisa ser reescrito: a chave antiga já não vale nada.
6. Depois, sem pressa: em *Configurações do projeto → Seus apps*, no Firebase, o app `55cf...` (o do `firebase_options`) deixa de ser usado. Dá para apagá-lo.

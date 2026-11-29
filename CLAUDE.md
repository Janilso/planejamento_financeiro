# App do Planejamento Financeiro

App Flutter (Android) pessoal e simples para controlar ganhos e gastos mês a mês. A API fica em `/home/janilso/projetos/backend/planejamento_financeiro_api`. A documentação técnica está em `docs/` (índice em `docs/README.md`), o contrato da API no Swagger dela (`/docs`) e os planos em `docs/superpowers/plans/`.

## Comandos

- `flutter test` e `flutter analyze`.
- `dart format lib test` (o hook do projeto formata cada `.dart` editado).
- Celular do usuário por ADB sem fio: `adb connect 192.168.15.21:45721` (a porta muda quando a depuração sem fio é religada; peça a nova ao usuário).
- Rodar no celular: `flutter run -d 192.168.15.21:45721 --dart-define-from-file=.env`. Com a API local (o `API_URL` do `.env` padrão): `adb -s 192.168.15.21:45721 reverse tcp:8080 tcp:8080`.

## Convenções

- Commits em pt-BR, no padrão `fix:`, `feat:`, `test:`, `docs:`, `ci:`, `chore:`, `style:`.
- TDD com `flutter_test` e dublês escritos à mão (sem libs de mock).
- O `AppLoad` e o logo do login (as folhas balançam) têm animação infinita: nos testes de widget, use `pump()` enquanto um deles estiver na tela.
- Antes de cada commit, pare e deixe o usuário revisar o código e testar no celular.
- Atualize o arquivo de `docs/` do assunto junto com a mudança.

## Armadilhas

- `AppFormats.stringMoneyToDouble` multiplicava valores por 100 ("R$ 15,00" virava 1500).
- Gerar meses mantendo o dia de hoje repete e pula meses nos dias 29 a 31: use o dia 1.
- A chave do mês ("MMM/YY", pt-BR, sem ponto, maiúsculas) precisa bater com a da API.
- O login usa Google + Firebase Auth; o seletor de conta no celular é sempre tocado pelo usuário.
- Toda a configuração (API e chaves do Firebase) vem do `.env` (modelo: `.env.example`), fora do git. Sem `--dart-define-from-file=.env` o build Android falha; não rode `flutterfire configure` nem recrie `google-services.json`/`firebase_options.dart` (a chave voltaria para o repositório). Mudou o `.env`? Reinstale o app.

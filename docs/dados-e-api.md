# Dados e API

## Models (`lib/models/`)

**`BalanceModel`:** um lançamento à vista ou uma parcela, como vem do `GET /balances`.

| Campo | Observação |
|---|---|
| `id` | Id do lançamento na API (o mesmo em todas as parcelas) |
| `name`, `type` | `type` é `gains` ou `expenses` |
| `value` | Valor da parcela (ou do lançamento à vista) |
| `totalValue` | Valor do lançamento inteiro; usado no formulário de edição |
| `installment`, `totalInstallments` | Parcela atual e total |
| `realized` | Se já aconteceu |
| `date`, `createdAt`, `updatedAt` | Datas |
| `isInstallmented` | `totalInstallments > 1` |

- `fromMap` lê o JSON da API.
- `toApiMap()` gera o corpo do `POST /balances`: `installment: 1` e a data em ISO UTC.

**`GroupBalanceModel`:** `gains` e `expenses` de um mês. **`MonthBalanceModel`:** o mapa `"NOV/26"` → `GroupBalanceModel`, no mesmo formato da resposta do `GET /balances`.

## Repositório (`lib/repository/balance.dart`)

| Método | Rota da API |
|---|---|
| `getBalances()` | `GET /balances` |
| `createBalance(balance)` | `POST /balances` |
| `updateBalance(id, fields)` | `PATCH /balances/:id` |
| `setInstallmentRealized(id, n, realized)` | `PATCH /balances/:id/installments/:n` |
| `deleteBalance(id)` | `DELETE /balances/:id` |

**`getBalances` converte fora da thread principal.** Ele pede a resposta em bytes (`ClientRequest.responseType: ResponseType.bytes`) e faz UTF-8, `jsonDecode` e `MonthBalanceModel.fromMap` num isolate (`parseBalancesInBackground`, que usa a função de nível superior `parseBalances`). Com 5 anos de histórico, o `fromMap` leva ~10 ms no celular e travaria a thread principal. As funções ficam no nível superior porque uma closure criada num método do repositório pode levar o `this` (e o Dio) para o isolate, que não os aceita. Uma resposta de erro também vem em bytes: o `HttpClient` a converte de volta em JSON para o `ApiException` achar a `message`.

O app não exclui parcelas soltas: mudar a quantidade de parcelas é pela edição (`updateBalance`). A rota `DELETE /balances/:id/installments/:n` continua na API, mas o app não a usa.

O contrato completo de cada rota (campos, regras e erros) está no Swagger da API, em `/docs`. Em produção a API não serve o Swagger (`/docs` responde 404): consulte-o rodando a API localmente.

## Erros

Uma resposta fora de 2xx vira `ApiException(status, message)`:

- **409** → "Você já tem um lançamento com esse nome.";
- **422** (`LimitError`, teto de 20.000 itens por usuário) segue a regra geral: a mensagem da API aparece no modal;
- se a API mandou `message`, ela é usada (as mensagens da API são em pt-BR);
- sem resposta → "Não foi possível falar com o servidor.".

O formulário mostra essa mensagem dentro do modal. A exclusão pela lista mostra sempre "Não foi possível excluir", numa SnackBar.

## Cliente HTTP (`lib/network/`)

- **`api_config.dart`:** `apiUrl` vem do `API_URL` do `.env` (`--dart-define-from-file=.env`; veja [Ambiente](ambiente.md)). O padrão é `http://127.0.0.1:8080`, que funciona no celular e no emulador com `adb reverse tcp:8080 tcp:8080`.
- **`http_client.dart`:** `DioFactory` cria o Dio com a URL e timeouts de 20 s. O `HttpClient` expõe `get`, `post`, `put`, `patch` e `delete` com `ClientRequest(url, body, headers, params)` e devolve `ClientResponse`; um erro HTTP é **lançado** como `ClientResponse`, que o repositório converte em `ApiException`.
- **`auth_interceptor.dart`:** o token e a renovação; veja [Autenticação e sessão](autenticacao-e-sessao.md).

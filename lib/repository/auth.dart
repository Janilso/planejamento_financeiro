import 'package:planejamento_financeiro/network/http_client.dart';
import 'package:planejamento_financeiro/repository/token_storage.dart';

// Fala com as rotas /auth da API. Usa um HttpClient sem o AuthInterceptor,
// para o refresh não disparar outro refresh.
class AuthRepository {
  AuthRepository(this._client, this._storage);

  final HttpClient _client;
  final TokenStorage _storage;

  Future<void> loginWithGoogleIdToken(String idToken) async {
    final response = await _client.post(
      ClientRequest(url: '/auth/login', body: {'googleToken': idToken}),
    );
    await _storage.save(_tokensFrom(response.data));
  }

  // true se renovou; false se a sessão não pode mais ser renovada.
  Future<bool> refresh() async {
    final current = await _storage.read();
    if (current == null) return false;
    try {
      final response = await _client.post(
        ClientRequest(
          url: '/auth/refresh',
          body: {'refreshToken': current.refreshToken},
        ),
      );
      await _storage.save(_tokensFrom(response.data));
      return true;
    } catch (_) {
      return false;
    }
  }

  // Revoga o refresh na API quando possível; os tokens locais sempre saem.
  // O token de acesso dura 15 minutos e o logout exige um válido: se ele já
  // venceu (401/403), renova uma vez e tenta de novo. Sem isso, o refresh
  // token continuaria valendo no servidor por até 15 dias.
  Future<void> logout() async {
    try {
      await _revokeSession();
    } on ClientResponse catch (error) {
      final expired = error.status == 401 || error.status == 403;
      if (expired && await refresh()) {
        try {
          await _revokeSession();
        } catch (_) {}
      }
    } catch (_) {}
    await _storage.clear();
  }

  Future<void> _revokeSession() async {
    final current = await _storage.read();
    if (current == null) return;
    await _client.post(
      ClientRequest(
        url: '/auth/logout',
        headers: {'Authorization': 'Bearer ${current.token}'},
      ),
    );
  }

  AuthTokens _tokensFrom(dynamic data) {
    final map = data as Map<String, dynamic>;
    return AuthTokens(
      token: map['token'] as String,
      refreshToken: map['refreshToken'] as String,
    );
  }
}

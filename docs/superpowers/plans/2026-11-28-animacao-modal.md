# Animação do modal — plano (TDD)

Design em `docs/superpowers/specs/2026-11-28-animacao-modal-design.md`. Código do experimento, só para consulta: `git show spike/animacao-modal:lib/spike_modal.dart`.

- [x] **1. Rota do modal + A2 (adicionar).** Teste primeiro: `test/widgets/modal_animado_test.dart` (abre pelo +, círculo cresce do centro do botão, conteúdo só depois de 0,5, fecha ao contrário, animações desligadas usam o modal padrão). Depois `lib/widgets/modal_animado.dart` (`abrirModalAdicionar`, rota, recorte circular) e o + da home.
- [x] **2. `Passo` nos campos do `FormBalance`** (aparecem em etapas; sem a rota, aparecem direto). Teste: sem `Cascata` por cima, nada muda.
- [x] **3. Editar: linha erguida.** Teste: no começo a cópia da linha está no lugar da linha e cresce 3% com sombra; sem nome e valor (`Balance(ocultarNomeEValor:)`).
- [x] **4. Editar: nome e valor voam até os campos.** Teste: a cada quadro, o texto voador está entre o ponto de partida e o texto real do campo (`RenderEditable`); no fim, as posições coincidem; ao fechar, voltam à linha. Registro dos campos (`VooCampos`) por chave global.
- [x] **5. Piscar a linha ao salvar.** Teste: depois do `onEdit`, a linha tem cor do tipo e volta ao normal.
- [x] **6. Fechamentos e erros:** tocar fora, arrastar, Excluir pelo modal e erro de salvar continuam funcionando (testes existentes de `home_test` devem passar sem mudança).
- [x] **7. Docs:** `tema-e-layout.md`, `home-e-lancamentos.md`, `testes.md`. Suíte e `flutter analyze` verdes.
- [ ] **8. Celular:** instalar o app de verdade, conferir as duas animações, **parar para revisão** antes do commit.

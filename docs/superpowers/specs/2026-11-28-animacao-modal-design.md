# Animação do modal de adicionar e de editar — design curto

**Intenção:** o modal de lançamento deixa de ser o deslize padrão do Flutter. Adicionar e editar têm animações diferentes, cada uma partindo do que a pessoa tocou.

**Abordagens consideradas** (experimento no celular com quatro de adicionar e quatro de editar):
- Adicionar: **A2 círculo a partir do + (escolhida, sem alterações)**; as outras eram o + virando o modal, o + virando × com mola e os campos em cascata.
- Editar: **E3 linha se destaca + E2 nome e valor voam (combinadas, escolhidas)**; as outras eram a linha virando o modal e os campos em cascata.

**Como funciona hoje:** o + da home (`FloatingActionButton`) e o toque numa linha (`Balance.onTap`, em `BalanceTabView`) chamam `baseModal`, um `showModalBottomSheet` padrão.

**Decisões:**
- **Rota própria** (`PopupRoute`, `lib/widgets/modal_animado.dart`) no lugar do bottom sheet, com a mesma aparência (alça, cantos de 16 dp, teclado empurrando o conteúdo). O `FormBalance` não muda de comportamento: só seus campos passam a aparecer em etapas (`Passo`).
- **Adicionar (A2), 550 ms:** o modal fica no lugar final e é revelado por um círculo que nasce no centro do + e cresce até cobrir o modal (`easeInOutCubic`); o conteúdo aparece entre 0,5 e 0,9. Fechar toca ao contrário, em 300 ms.
- **Editar (E3 + E2), 700 ms:**
  1. **0 a 0,25:** a linha tocada ganha sombra e cresce 3%, acima do fundo escuro (uma cópia da linha, sem nome e valor, no mesmo lugar).
  2. **0,15 a 0,85:** o modal sobe de baixo.
  3. **0,25 a 0,9:** o nome e o valor da linha voam, cada um até o texto do seu campo. O destino é **medido ao vivo** a cada quadro (a posição real do texto dentro do campo, com a subida do modal e o teclado já contados), então os dois pousam exatamente em cima do texto do campo. O tamanho do texto e a cor vão da cor do tipo para a do campo; o nome e o valor acompanham a escala de 3% da linha.
  4. **0,85 a 1:** o formulário aparece (a troca do texto voador pelo do campo não se nota).
  Fechar toca ao contrário: o texto volta para a linha.
- **Ao salvar:** a linha pisca na cor do tipo (800 ms), para confirmar qual foi alterada.
- **Animações desligadas no sistema:** os dois abrem com o `baseModal` de hoje.
- **Excluir, arrastar e as demais telas** não mudam.

**Fora:** as outras seis versões, a faixa de demonstração e o repositório falso do experimento (ficam na branch `spike/animacao-modal`, sem push, e serão apagados).

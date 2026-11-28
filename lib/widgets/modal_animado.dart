import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planejamento_financeiro/theme/colors.dart';
import 'package:planejamento_financeiro/theme/spacing.dart';
import 'package:planejamento_financeiro/widgets/base_modal.dart';

// Os modais de lançamento, no lugar do deslize padrão do bottom sheet:
//
// - Adicionar: um círculo nasce no centro do botão + e cresce até revelar o
//   modal (550 ms); o formulário aparece depois de o círculo abrir.
// - Editar (700 ms): a linha tocada ergue (sombra e +3%) acima do fundo escuro,
//   o modal sobe e o nome e o valor da linha voam até o texto dos próprios
//   campos, medido ao vivo, então pousam exatamente em cima. O formulário
//   aparece no fim.
//
// Com as animações desligadas no sistema, os dois usam o `baseModal` padrão.

// Folha estendida abaixo da tela: o modal nunca deixa vão embaixo.
const _extra = 40.0;
const _erguer = 0.03;

/// Os campos do formulário entram em etapas, ligados à animação da rota. Fora
/// de uma rota animada (`Etapas` ausente), aparecem direto.
class Etapas extends InheritedWidget {
  const Etapas({
    super.key,
    required this.anim,
    required this.inicio,
    required this.passo,
    required this.duracao,
    this.sobe = 0,
    required super.child,
  });

  final Animation<double> anim;
  final double inicio;
  final double passo;
  final double duracao;
  // Quantos dp o campo sobe enquanto aparece (0: só aparece).
  final double sobe;

  static Etapas? maybeOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<Etapas>();

  @override
  bool updateShouldNotify(Etapas old) =>
      anim != old.anim ||
      inicio != old.inicio ||
      passo != old.passo ||
      duracao != old.duracao ||
      sobe != old.sobe;
}

class Etapa extends StatelessWidget {
  const Etapa(this.indice, this.child, {super.key});

  final int indice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final e = Etapas.maybeOf(context);
    if (e == null) return child;
    final ini = e.inicio + indice * e.passo;
    final intervalo = Interval(
      ini,
      math.min(1.0, ini + e.duracao),
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: e.anim,
      builder: (_, filho) {
        final v = intervalo.transform(e.anim.value);
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, e.sobe * (1 - v)),
            child: filho,
          ),
        );
      },
      child: child,
    );
  }
}

/// As chaves dos campos Nome e Valor: a rota de edição mede onde o texto de
/// cada um fica para os textos voadores pousarem exatamente nele.
class VooCampos extends InheritedWidget {
  const VooCampos({
    super.key,
    required this.nome,
    required this.valor,
    required super.child,
  });

  final GlobalKey nome;
  final GlobalKey valor;

  static VooCampos? maybeOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<VooCampos>();

  @override
  bool updateShouldNotify(VooCampos old) => false;
}

Rect _retanguloDe(BuildContext ctx) {
  final box = ctx.findRenderObject() as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

// O retângulo (na tela) do primeiro texto igual a `texto` dentro de `ctx`.
Rect? _achaTexto(BuildContext ctx, String texto) {
  Rect? achado;
  void visita(Element e) {
    if (achado != null) return;
    if (e is RenderObjectElement) {
      final ro = e.renderObject;
      if (ro is RenderParagraph && ro.text.toPlainText() == texto) {
        achado = ro.localToGlobal(Offset.zero) & ro.size;
        return;
      }
    }
    e.visitChildren(visita);
  }

  (ctx as Element).visitChildren(visita);
  return achado;
}

// Onde (na tela) fica o texto digitado do campo, ou nulo se ainda não existe.
Offset? _origemDoTexto(GlobalKey chave) {
  RenderEditable? editavel;
  void visita(Element e) {
    if (editavel != null) return;
    if (e is RenderObjectElement && e.renderObject is RenderEditable) {
      editavel = e.renderObject as RenderEditable;
      return;
    }
    e.visitChildren(visita);
  }

  (chave.currentContext as Element?)?.visitChildren(visita);
  final r = editavel;
  if (r == null || !r.attached || !r.hasSize) return null;
  return r.localToGlobal(Offset.zero);
}

Future<void> abrirModalAdicionar(BuildContext botaoCtx, Widget form) async {
  if (MediaQuery.disableAnimationsOf(botaoCtx)) {
    return baseModal(botaoCtx, form);
  }
  await Navigator.of(botaoCtx).push(
    _ModalRoute(
      modo: _Modo.adicionar,
      corpo: form,
      origem: _retanguloDe(botaoCtx),
    ),
  );
}

/// `linha` é a cópia da linha que ergue (o app passa um `Balance` igual ao da
/// lista); `nome` e `valor` são os textos exatos que a linha mostra.
Future<void> abrirModalEdicao(
  BuildContext linhaCtx,
  Widget form, {
  required Widget linha,
  required String nome,
  required String valor,
  required Color tone,
}) async {
  if (MediaQuery.disableAnimationsOf(linhaCtx)) {
    return baseModal(linhaCtx, form);
  }
  await Navigator.of(linhaCtx).push(
    _ModalRoute(
      modo: _Modo.editar,
      corpo: form,
      origem: _retanguloDe(linhaCtx),
      linha: linha,
      nome: nome,
      valor: valor,
      textoNome: _achaTexto(linhaCtx, nome),
      textoValor: _achaTexto(linhaCtx, valor),
      tone: tone,
    ),
  );
}

enum _Modo { adicionar, editar }

class _ModalRoute extends PopupRoute<void> {
  _ModalRoute({
    required this.modo,
    required this.corpo,
    required this.origem,
    this.linha,
    this.nome,
    this.valor,
    this.textoNome,
    this.textoValor,
    this.tone,
  });

  final _Modo modo;
  final Widget corpo;
  final Rect origem;
  final Widget? linha;
  final String? nome;
  final String? valor;
  final Rect? textoNome;
  final Rect? textoValor;
  final Color? tone;

  @override
  Color? get barrierColor => Colors.black54;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Fechar';
  @override
  Duration get transitionDuration =>
      Duration(milliseconds: modo == _Modo.adicionar ? 550 : 700);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _Folha(rota: this, a: animation);
}

class _Folha extends StatefulWidget {
  const _Folha({required this.rota, required this.a});

  final _ModalRoute rota;
  final Animation<double> a;

  @override
  State<_Folha> createState() => _FolhaState();
}

class _FolhaState extends State<_Folha> {
  final _folha = GlobalKey();
  final _campoNome = GlobalKey();
  final _campoValor = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final r = widget.rota;
    final a = widget.a;
    final editar = r.modo == _Modo.editar;
    final tela = MediaQuery.sizeOf(context);

    Widget corpo = SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.base,
          right: AppSpacing.base,
          bottom: MediaQuery.of(context).viewInsets.bottom + _extra,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                width: 72,
                height: 4,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
                  color: AppColors.grayLight,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            r.corpo,
          ],
        ),
      ),
    );
    if (editar) {
      corpo = VooCampos(nome: _campoNome, valor: _campoValor, child: corpo);
    }
    corpo = Etapas(
      anim: a,
      inicio: editar ? 0.85 : 0.5,
      passo: 0,
      duracao: editar ? 0.15 : 0.4,
      sobe: editar ? 0 : 14,
      child: corpo,
    );

    Widget folha = Material(
      color: AppColors.white,
      elevation: 5,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: corpo,
    );

    if (editar) {
      const sobe = Interval(0.15, 0.85, curve: Curves.easeOutCubic);
      folha = AnimatedBuilder(
        animation: a,
        builder: (_, filho) => FractionalTranslation(
          translation: Offset(0, 1 - sobe.transform(a.value)),
          child: filho,
        ),
        child: folha,
      );
    } else {
      folha = ClipPath(
        clipper: _Circulo(a: a, origem: r.origem, tela: tela),
        child: folha,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        if (editar) _linhaErguida(r, a),
        Positioned(
          left: 0,
          right: 0,
          bottom: -_extra,
          child: KeyedSubtree(key: _folha, child: folha),
        ),
        if (editar) _voo(context, r, a),
      ],
    );
  }

  // A cópia da linha, sem nome e valor (voam à parte), ergue com sombra.
  Widget _linhaErguida(_ModalRoute r, Animation<double> a) =>
      Positioned.fromRect(
        rect: r.origem,
        child: AnimatedBuilder(
          animation: a,
          builder: (_, filho) {
            final t = Curves.easeOut.transform(
              const Interval(0, 0.25).transform(a.value),
            );
            return Transform.scale(
              scale: 1 + _erguer * t,
              child: Material(
                key: const ValueKey('linha-erguida'),
                color: AppColors.white,
                elevation: 14 * t,
                borderRadius: BorderRadius.circular(8 * t),
                child: filho,
              ),
            );
          },
          child: r.linha,
        ),
      );

  // Nome e valor: saem de cima dos textos da linha (já erguida) e pousam sobre
  // o texto de cada campo, medido a cada quadro.
  Widget _voo(BuildContext context, _ModalRoute r, Animation<double> a) {
    final estilo = Theme.of(context).textTheme.bodyLarge!;
    return AnimatedBuilder(
      animation: a,
      builder: (_, _) {
        final erguida = Curves.easeOut.transform(
          const Interval(0, 0.25).transform(a.value),
        );
        final s0 = 1 + _erguer * erguida;
        final t = Curves.easeInOutCubic.transform(
          const Interval(0.25, 0.9).transform(a.value),
        );
        final opacidade = a.value < 0.88
            ? 1.0
            : (1 - (a.value - 0.88) / 0.12).clamp(0.0, 1.0);
        final c = r.origem.center;

        Widget texto(
          Key chave,
          String texto,
          Rect? linha,
          GlobalKey campo,
          Color cor,
        ) {
          if (linha == null) return const SizedBox.shrink();
          final ini = c + (linha.topLeft - c) * s0;
          final fim = _origemDoTexto(campo) ?? ini;
          final p = Offset.lerp(ini, fim, t)!;
          return Positioned(
            left: p.dx,
            top: p.dy,
            child: IgnorePointer(
              child: Transform.scale(
                alignment: Alignment.topLeft,
                scale: s0 + (1 - s0) * t,
                child: Text(
                  texto,
                  key: chave,
                  maxLines: 1,
                  softWrap: false,
                  style: estilo.copyWith(
                    color: Color.lerp(cor, AppColors.black, t),
                  ),
                ),
              ),
            ),
          );
        }

        return Opacity(
          opacity: opacidade,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              texto(
                const ValueKey('voo-nome'),
                r.nome ?? '',
                r.textoNome,
                _campoNome,
                AppColors.black,
              ),
              texto(
                const ValueKey('voo-valor'),
                r.valor ?? '',
                r.textoValor,
                _campoValor,
                r.tone ?? AppColors.black,
              ),
            ],
          ),
        );
      },
    );
  }
}

// Um círculo que nasce no centro do botão e cresce até cobrir a folha.
class _Circulo extends CustomClipper<Path> {
  _Circulo({required this.a, required this.origem, required this.tela})
    : super(reclip: a);

  final Animation<double> a;
  final Rect origem;
  final Size tela;

  @override
  Path getClip(Size size) {
    final t = Curves.easeInOutCubic.transform(a.value);
    final topo = tela.height + _extra - size.height;
    final centro = origem.shift(Offset(0, -topo)).center;
    final cheio = Offset.zero & size;
    final maior = [
      cheio.topLeft,
      cheio.topRight,
      cheio.bottomLeft,
      cheio.bottomRight,
    ].map((p) => (p - centro).distance).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: centro, radius: maior * t));
  }

  @override
  bool shouldReclip(_Circulo old) => true;
}

/// Pisca a linha na cor do tipo quando `salva` recebe a sua `chave`.
class LinhaPisca extends StatefulWidget {
  const LinhaPisca({
    super.key,
    required this.chave,
    required this.salva,
    required this.tone,
    required this.child,
  });

  final String chave;
  final ValueNotifier<String?> salva;
  final Color tone;
  final Widget child;

  @override
  State<LinhaPisca> createState() => _LinhaPiscaState();
}

class _LinhaPiscaState extends State<LinhaPisca>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void initState() {
    super.initState();
    widget.salva.addListener(_ouvir);
  }

  void _ouvir() {
    if (widget.salva.value != widget.chave) return;
    widget.salva.value = null;
    if (!MediaQuery.disableAnimationsOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.salva.removeListener(_ouvir);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => ColoredBox(
              key: const ValueKey('pisca'),
              color: widget.tone.withAlpha(
                (90 * math.sin(math.pi * _c.value)).round(),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

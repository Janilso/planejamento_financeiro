import 'package:flutter/rendering.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planejamento_financeiro/commons/formats.dart';
import 'package:planejamento_financeiro/models/balance.dart';
import 'package:planejamento_financeiro/theme/colors.dart';
import 'package:planejamento_financeiro/theme/theme.dart';
import 'package:planejamento_financeiro/widgets/balance/balance.dart';
import 'package:planejamento_financeiro/widgets/formBalance/form_balance.dart';
import 'package:planejamento_financeiro/widgets/modal_animado.dart';

import '../helpers.dart';

void main() {
  setUpAll(setUpPtBr);

  final salario = BalanceModel(
    id: 'sal',
    name: 'Salário',
    value: 5000,
    type: 'gains',
    realized: true,
  );

  Future<void> montar(
    WidgetTester tester,
    Widget corpo, {
    bool semAnimacao = false,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.defaultTheme,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          ...GlobalMaterialLocalizations.delegates,
          FormBuilderLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacao),
          child: child!,
        ),
        home: Scaffold(body: corpo),
      ),
    );
  }

  Widget botaoMais() => Align(
    alignment: Alignment.bottomRight,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Builder(
        builder: (context) => FloatingActionButton(
          onPressed: () => abrirModalAdicionar(context, const FormBalance()),
          child: const Icon(Icons.add),
        ),
      ),
    ),
  );

  Widget linha() => Align(
    alignment: Alignment.topCenter,
    child: Padding(
      padding: const EdgeInsets.only(top: 120),
      child: Builder(
        builder: (context) => Balance(
          name: salario.name,
          value: salario.value,
          onTap: () => abrirModalEdicao(
            context,
            FormBalance(balanceEdit: salario, onDelete: () async {}),
            linha: Balance(
              name: salario.name,
              value: salario.value,
              ocultarNomeEValor: true,
            ),
            nome: salario.name,
            valor: AppFormats.valueToMoney(salario.value),
            tone: AppColors.primary,
          ),
        ),
      ),
    ),
  );

  Future<void> passar(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  // O recorte do modal (círculo), no sistema de coordenadas do próprio modal.
  Rect recorte(WidgetTester tester) {
    final render = tester.renderObject<RenderClipPath>(
      find.byType(ClipPath).last,
    );
    return render.clipper!.getClip(render.size).getBounds();
  }

  double opacidade(WidgetTester tester, String texto) => tester
      .widgetList<Opacity>(
        find.ancestor(of: find.text(texto), matching: find.byType(Opacity)),
      )
      .fold(1.0, (a, o) => a * o.opacity);

  group('adicionar (círculo a partir do +)', () {
    testWidgets(
      'o círculo nasce no centro do botão e cresce até cobrir o modal',
      (tester) async {
        await montar(tester, botaoMais());
        final centro = tester.getCenter(find.byType(FloatingActionButton));
        await tester.tap(find.byType(FloatingActionButton));
        await passar(tester, 100);

        final cedo = recorte(tester);
        final folha = tester.getRect(find.byType(ClipPath).last);
        expect(cedo.width, lessThan(folha.width / 2));
        // O centro do círculo é o do botão (convertido para o modal).
        expect(cedo.center.dx + folha.left, closeTo(centro.dx, 1));
        expect(cedo.center.dy + folha.top, closeTo(centro.dy, 1));

        await passar(tester, 600);
        final fim = recorte(tester);
        expect(fim.width, greaterThanOrEqualTo(folha.width));
        expect(fim.height, greaterThanOrEqualTo(folha.height));
      },
    );

    testWidgets('o formulário só aparece depois de o círculo abrir', (
      tester,
    ) async {
      await montar(tester, botaoMais());
      await tester.tap(find.byType(FloatingActionButton));
      await passar(tester, 100);
      expect(opacidade(tester, 'Novo ganho'), 0.0);
      await passar(tester, 600);
      expect(opacidade(tester, 'Novo ganho'), 1.0);
    });

    testWidgets('tocar fora fecha o modal', (tester) async {
      await montar(tester, botaoMais());
      await tester.tap(find.byType(FloatingActionButton));
      await passar(tester, 700);
      await tester.tapAt(const Offset(10, 10));
      await passar(tester, 400);
      expect(find.text('Novo ganho'), findsNothing);
    });

    testWidgets('com animações desligadas, abre o modal padrão', (
      tester,
    ) async {
      await montar(tester, botaoMais(), semAnimacao: true);
      await tester.tap(find.byType(FloatingActionButton));
      await passar(tester, 400);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Novo ganho'), findsOneWidget);
    });
  });

  group('editar (linha erguida + nome e valor voando)', () {
    Offset topoDoTexto(WidgetTester tester, Finder f) => tester.getTopLeft(f);
    Finder vooNome() => find.byKey(const ValueKey('voo-nome'));
    Finder vooValor() => find.byKey(const ValueKey('voo-valor'));
    Finder campo(int i) => find
        .descendant(
          of: find.byType(FormBuilderTextField).at(i),
          matching: find.byType(EditableText),
        )
        .first;

    testWidgets('a linha ergue: cresce 3% com sombra, sem nome e valor', (
      tester,
    ) async {
      await montar(tester, linha());
      final antes = tester.getSize(find.byType(Balance));
      await tester.tap(find.byType(Balance));
      await passar(tester, 200);
      final erguida = find.byKey(const ValueKey('linha-erguida'));
      expect(erguida, findsOneWidget);
      final larguraNaTela =
          tester.getBottomRight(erguida).dx - tester.getTopLeft(erguida).dx;
      expect(larguraNaTela, closeTo(antes.width * 1.03, 1));
      expect(tester.widget<Material>(erguida).elevation, greaterThan(0));
      // O nome e o valor da cópia estão escondidos: só os que voam aparecem.
      final copia = find.descendant(
        of: erguida,
        matching: find.text('Salário'),
      );
      expect(opacidadeDe(tester, copia), 0.0);
    });

    testWidgets('o nome e o valor começam em cima dos da linha', (
      tester,
    ) async {
      await montar(tester, linha());
      final nomeNaLinha = tester.getTopLeft(find.text('Salário'));
      await tester.tap(find.byType(Balance));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(topoDoTexto(tester, vooNome()).dx, closeTo(nomeNaLinha.dx, 3));
      expect(topoDoTexto(tester, vooNome()).dy, closeTo(nomeNaLinha.dy, 3));
    });

    testWidgets('no meio do caminho estão entre a linha e o campo', (
      tester,
    ) async {
      await montar(tester, linha());
      final nomeNaLinha = tester.getTopLeft(find.text('Salário'));
      await tester.tap(find.byType(Balance));
      await passar(tester, 400);
      final p = topoDoTexto(tester, vooNome());
      final c = topoDoTexto(tester, campo(0));
      expect(p.dy, greaterThan(nomeNaLinha.dy));
      expect(p.dy, lessThan(c.dy));
    });

    testWidgets('no fim pousam exatamente em cima do texto dos campos', (
      tester,
    ) async {
      await montar(tester, linha());
      await tester.tap(find.byType(Balance));
      await passar(tester, 900);
      final nome = topoDoTexto(tester, vooNome());
      final valor = topoDoTexto(tester, vooValor());
      expect(nome.dx, closeTo(topoDoTexto(tester, campo(0)).dx, 0.5));
      expect(nome.dy, closeTo(topoDoTexto(tester, campo(0)).dy, 0.5));
      expect(valor.dx, closeTo(topoDoTexto(tester, campo(1)).dx, 0.5));
      expect(valor.dy, closeTo(topoDoTexto(tester, campo(1)).dy, 0.5));
    });

    testWidgets('o formulário só aparece quando os textos pousam', (
      tester,
    ) async {
      await montar(tester, linha());
      await tester.tap(find.byType(Balance));
      await passar(tester, 300);
      expect(opacidade(tester, 'Editar ganho'), 0.0);
      // O Excluir também espera: não aparece com o modal ainda subindo.
      expect(opacidade(tester, 'Excluir'), 0.0);
      await passar(tester, 600);
      expect(opacidade(tester, 'Editar ganho'), 1.0);
      expect(opacidade(tester, 'Excluir'), 1.0);
    });

    testWidgets('tocar fora fecha e leva os textos de volta', (tester) async {
      await montar(tester, linha());
      await tester.tap(find.byType(Balance));
      await passar(tester, 900);
      await tester.tapAt(const Offset(10, 10));
      await passar(tester, 400);
      expect(find.text('Editar ganho'), findsNothing);
      expect(vooNome(), findsNothing);
    });

    testWidgets('com animações desligadas, abre o modal padrão', (
      tester,
    ) async {
      await montar(tester, linha(), semAnimacao: true);
      await tester.tap(find.byType(Balance));
      await passar(tester, 400);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Editar ganho'), findsOneWidget);
    });
  });

  group('piscar a linha ao salvar', () {
    testWidgets('a linha ganha a cor do tipo e volta ao normal', (
      tester,
    ) async {
      final salva = ValueNotifier<String?>(null);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LinhaPisca(
              chave: 'a',
              salva: salva,
              tone: AppColors.primary,
              child: const SizedBox(width: 100, height: 50),
            ),
          ),
        ),
      );
      Color cor() =>
          tester.widget<ColoredBox>(find.byKey(const ValueKey('pisca'))).color;
      expect(cor().a, 0.0);
      salva.value = 'b'; // outra linha: nada acontece
      await tester.pump(const Duration(milliseconds: 400));
      expect(cor().a, 0.0);
      salva.value = 'a';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(cor().a, greaterThan(0.0));
      await tester.pump(const Duration(milliseconds: 600));
      expect(cor().a, 0.0);
    });
  });
}

double opacidadeDe(WidgetTester tester, Finder f) => tester
    .widgetList<Opacity>(find.ancestor(of: f, matching: find.byType(Opacity)))
    .fold(1.0, (a, o) => a * o.opacity);

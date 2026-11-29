import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planejamento_financeiro/models/balance.dart';
import 'package:planejamento_financeiro/theme/colors.dart';
import 'package:planejamento_financeiro/theme/theme.dart';
import 'package:planejamento_financeiro/widgets/delete_dialog.dart';

void main() {
  final parcelado = BalanceModel(
    name: 'TV',
    value: 100,
    type: 'expenses',
    installment: 2,
    totalInstallments: 3,
  );
  final aVista = BalanceModel(name: 'Aluguel', value: 100, type: 'expenses');

  // Abre o diálogo e devolve uma função que lê o resultado depois.
  Future<bool Function()> open(WidgetTester tester, BalanceModel b) async {
    bool? result;
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.defaultTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await confirmDeleteBalance(context, b);
                done = true;
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return () {
      expect(done, isTrue);
      return result!;
    };
  }

  testWidgets('parcelado avisa que todas as parcelas serão excluídas', (
    tester,
  ) async {
    final res = await open(tester, parcelado);
    expect(find.text('Excluir "TV"?'), findsOneWidget);
    expect(
      find.text(
        'Este lançamento tem 3 parcelas. Todas serão excluídas. '
        'Esta ação não pode ser desfeita.',
      ),
      findsOneWidget,
    );
    // Só há Cancelar e Excluir: não existe excluir apenas uma parcela.
    expect(find.text('Todas'), findsNothing);
    expect(find.text('Só esta'), findsNothing);
    expect(find.text('Só a última'), findsNothing);
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(res(), isTrue);
  });

  testWidgets('à vista explica e devolve true em Excluir', (tester) async {
    final res = await open(tester, aVista);
    expect(find.text('Esta ação não pode ser desfeita.'), findsOneWidget);
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(res(), isTrue);
  });

  testWidgets('Cancelar devolve false', (tester) async {
    final res = await open(tester, aVista);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(res(), isFalse);
  });

  testWidgets('fechar tocando fora devolve false', (tester) async {
    final res = await open(tester, parcelado);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(res(), isFalse);
  });

  testWidgets('a ação destrutiva fica em perigo', (tester) async {
    await open(tester, parcelado);
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Excluir'),
    );
    expect(button.style!.foregroundColor!.resolve({}), AppColors.danger);
  });

  testWidgets('contraste e área de toque', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, parcelado);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}

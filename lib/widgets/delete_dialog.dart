import 'package:material_ui/material_ui.dart';
import 'package:planejamento_financeiro/models/balance.dart';
import 'package:planejamento_financeiro/theme/colors.dart';

// Pede a confirmação para excluir o lançamento inteiro (com todas as parcelas,
// se for parcelado). Devolve true se a pessoa confirmou; Cancelar e fechar o
// diálogo devolvem false. Mudar a quantidade de parcelas é pela edição.
Future<bool> confirmDeleteBalance(
  BuildContext context,
  BalanceModel balance,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Excluir "${balance.name}"?'),
      content: Text(
        balance.isInstallmented
            ? 'Este lançamento tem ${balance.totalInstallments} parcelas. '
                  'Todas serão excluídas. Esta ação não pode ser desfeita.'
            : 'Esta ação não pode ser desfeita.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';

/// Botones Aceptar, Editar y Rechazar de una sugerencia.
///
/// Se escribe una sola vez y lo usan la tarjeta de bloques sugeridos (F-04)
/// y la tarjeta de fechas sugeridas (F-05). No guarda estado: recibe la
/// decisión actual para resaltar el botón elegido y avisa cada toque con
/// su función.
class DecisionButtons extends StatelessWidget {
  final RecommendationDecision decision;
  final VoidCallback? onAccept;
  final VoidCallback? onEdit;
  final VoidCallback? onReject;

  /// Sufijo de las llaves de prueba: con 'formulario' quedan
  /// 'accept_formulario', 'edit_formulario' y 'reject_formulario'.
  final String? keySuffix;

  const DecisionButtons({
    super.key,
    required this.decision,
    required this.onAccept,
    required this.onEdit,
    required this.onReject,
    this.keySuffix,
  });

  // Arma la llave de un botón solo si quien usa el componente dio un sufijo.
  Key? _key(String action) =>
      keySuffix == null ? null : Key('${action}_$keySuffix');

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _DecisionButton(
          key: _key('accept'),
          label: 'Aceptar',
          icon: Icons.check_rounded,
          selected: decision == RecommendationDecision.aceptado,
          onPressed: onAccept,
        ),
        _DecisionButton(
          key: _key('edit'),
          label: 'Editar',
          icon: Icons.edit_outlined,
          selected: decision == RecommendationDecision.editado,
          onPressed: onEdit,
        ),
        _DecisionButton(
          key: _key('reject'),
          label: 'Rechazar',
          icon: Icons.close_rounded,
          selected: decision == RecommendationDecision.rechazado,
          onPressed: onReject,
        ),
      ],
    );
  }
}

/// Un botón de decisión: negro con texto blanco si está elegido,
/// blanco con borde gris si no.
class _DecisionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onPressed;

  const _DecisionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.white : AppColors.black;

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: foreground),
      label: Text(label, style: TextStyle(color: foreground)),
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: selected ? AppColors.black : AppColors.white,
        side: BorderSide(color: selected ? AppColors.black : AppColors.gray300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

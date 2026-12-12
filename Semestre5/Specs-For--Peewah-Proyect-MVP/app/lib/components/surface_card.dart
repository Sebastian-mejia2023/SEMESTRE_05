import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Recuadro blanco con borde gris claro y esquinas redondeadas.
///
/// Es la base visual de las tarjetas de la app: lo usan el formulario del
/// inicio de sesión, el encabezado de la lista de eventos, el encabezado del
/// detalle, el estado vacío y `SectionCard`. Así el recuadro se define en un
/// solo lugar y cada pantalla solo dice qué va adentro.
class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.gray200),
      ),
      child: child,
    );
  }
}

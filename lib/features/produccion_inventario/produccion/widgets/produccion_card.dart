import 'package:flutter/material.dart';

import '../../../../core/datos/taller_modelos.dart';
import '../../../../core/tema/eslabon_tema.dart';
import '../../../../core/widgets/es_widgets.dart';

/// Colores de estado de la producción (iguales a COLOR_ESTADO de la web).
Color colorEstadoProduccion(String estado) => switch (estado) {
      EstadoProduccion.enProduccion => EsColor.warning,
      EstadoProduccion.finalizada => EsColor.success,
      _ => EsColor.gris,
    };

IconData iconoEstadoProduccion(String estado) => switch (estado) {
      EstadoProduccion.enProduccion => Icons.autorenew_rounded,
      EstadoProduccion.finalizada => Icons.check_circle_rounded,
      _ => Icons.schedule_rounded,
    };

/// Tarjeta de una producción en la lista: ID, remisión, cliente, estado y avance.
class ProduccionCard extends StatelessWidget {
  const ProduccionCard({super.key, required this.produccion, required this.onTap});

  final Produccion produccion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = EsTema.of(context);
    final p = produccion;
    final color = colorEstadoProduccion(p.estado);

    return EsTarjeta(
      onTap: onTap,
      colorAcento: color,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EsIdBadge(p.id),
              const SizedBox(width: 6),
              EsIdBadge(p.idRemision, color: EsColor.info),
              const Spacer(),
              EsPill(p.estado, color: color, icono: iconoEstadoProduccion(p.estado)),
            ],
          ),
          const SizedBox(height: 10),
          Text(p.cliente,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EsTexto.cuerpoFuerte(t.fg).copyWith(fontSize: 14.5)),
          const SizedBox(height: 2),
          Text(
            '${p.lineas.isEmpty ? '' : p.lineas.first.prenda} · ${p.lineas.map((l) => l.talla).join(', ')}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EsTexto.pequeno(t.subtle),
          ),
          const SizedBox(height: 12),
          EsBarraAvance(porcentaje: p.porcentajeAvance),
          const SizedBox(height: 10),
          Row(
            children: [
              _mini(t, Icons.checkroom_rounded, '${p.prendasTerminadas}/${p.totalPrendas} prendas'),
              const SizedBox(width: 12),
              if (p.totalDefectuoso > 0)
                _mini(t, Icons.report_problem_outlined, '${p.totalDefectuoso} defect.',
                    color: EsColor.danger),
              const Spacer(),
              Icon(Icons.event_rounded, size: 13, color: t.subtle),
              const SizedBox(width: 4),
              Text(fechaCorta(p.fechaEntrega), style: EsTexto.pequeno(t.subtle)),
            ],
          ),
          if (p.reprocesoActivo) ...[
            const SizedBox(height: 8),
            const EsPill('En reproceso', color: EsColor.danger, icono: Icons.replay_rounded),
          ],
        ],
      ),
    );
  }

  Widget _mini(EsTema t, IconData icono, String texto, {Color? color}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 13, color: color ?? t.subtle),
          const SizedBox(width: 4),
          Text(texto, style: EsTexto.pequeno(color ?? t.subtle).copyWith(fontWeight: FontWeight.w600)),
        ],
      );
}

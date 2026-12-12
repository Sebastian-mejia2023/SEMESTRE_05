import 'package:flutter/material.dart';

import 'package:app/theme/app_colors.dart';

/// Campos para escribir el día y la hora de una actividad que no tiene
/// pareja en el evento de origen (F-06, opción A de TS-06).
///
/// Guarda solo su borrador; avisa con `onChanged(día, hora)` cada vez que
/// cambia algo. La hora es nula hasta que se elige.
class ActivityDetailsInput extends StatefulWidget {
  final int index;
  final String name;
  final int initialDay;
  final void Function(int day, String? time) onChanged;

  const ActivityDetailsInput({
    super.key,
    required this.index,
    required this.name,
    required this.initialDay,
    required this.onChanged,
  });

  @override
  State<ActivityDetailsInput> createState() => _ActivityDetailsInputState();
}

class _ActivityDetailsInputState extends State<ActivityDetailsInput> {
  late final _dayController = TextEditingController(
    text: '${widget.initialDay}',
  );
  String? _time;

  @override
  void dispose() {
    _dayController.dispose();
    super.dispose();
  }

  int get _day => int.tryParse(_dayController.text.trim()) ?? 0;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !mounted) return;
    final hour = picked.hour.toString().padLeft(2, '0');
    final minute = picked.minute.toString().padLeft(2, '0');
    setState(() => _time = '$hour:$minute');
    widget.onChanged(_day, _time);
  }

  @override
  Widget build(BuildContext context) {
    return _DetailsRow(
      name: widget.name,
      error: _time == null ? 'Escribe la hora de esta actividad' : null,
      children: [
        SizedBox(
          width: 150,
          child: TextField(
            key: Key('activity_day_input_${widget.index}'),
            controller: _dayController,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: const InputDecoration(
              labelText: 'Día (0 = día del evento)',
              isDense: true,
            ),
            onChanged: (_) => widget.onChanged(_day, _time),
          ),
        ),
        OutlinedButton.icon(
          key: Key('activity_time_button_${widget.index}'),
          onPressed: _pickTime,
          icon: const Icon(Icons.schedule_rounded, size: 18),
          label: Text(_time ?? 'Elegir hora'),
        ),
      ],
    );
  }
}

/// Campo para escribir cuántos días antes del evento vence una tarea que no
/// tiene pareja en el evento de origen. Avisa con `onChanged(días)`; los
/// días son nulos mientras el texto no sea un número de 0 en adelante.
class TaskDetailsInput extends StatefulWidget {
  final int index;
  final String name;
  final void Function(int? daysBeforeDue) onChanged;

  const TaskDetailsInput({
    super.key,
    required this.index,
    required this.name,
    required this.onChanged,
  });

  @override
  State<TaskDetailsInput> createState() => _TaskDetailsInputState();
}

class _TaskDetailsInputState extends State<TaskDetailsInput> {
  final _controller = TextEditingController();
  int? _days;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    final parsed = int.tryParse(text.trim());
    // `tasks.days_before_due` no acepta negativos.
    setState(() => _days = parsed != null && parsed >= 0 ? parsed : null);
    widget.onChanged(_days);
  }

  @override
  Widget build(BuildContext context) {
    return _DetailsRow(
      name: widget.name,
      error: _days == null ? 'Escribe cuántos días antes vence' : null,
      children: [
        SizedBox(
          width: 150,
          child: TextField(
            key: Key('task_days_input_${widget.index}'),
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Días antes del evento',
              isDense: true,
            ),
            onChanged: _changed,
          ),
        ),
      ],
    );
  }
}

/// Fila con el nombre del elemento, sus campos y el aviso de lo que falta.
class _DetailsRow extends StatelessWidget {
  final String name;
  final String? error;
  final List<Widget> children;

  const _DetailsRow({
    required this.name,
    required this.error,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
          if (error != null) ...[
            const SizedBox(height: 4),
            Text(
              error!,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

Future<String?> showLabelDialog(BuildContext context, String currentLabel) {
  final ctrl = TextEditingController(text: currentLabel);
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Editar etiqueta del dispositivo'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Etiqueta'),
        onSubmitted: (_) => Navigator.pop(ctx, ctrl.text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
}

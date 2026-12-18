import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Tarjeta de lista con título, contenido desplazable y total.
class PanelListaCierre extends StatelessWidget {
  final String titulo;
  final String total;
  final List<Widget> children;

  const PanelListaCierre({
    super.key,
    required this.titulo,
    required this.total,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 280,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    titulo,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const Divider(),
                ...children,
                const Divider(),
                Semantics(
                  label: 'Total $titulo: $total',
                  child: Text(
                    'Total: $total',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Monto y acciones editar/eliminar con área táctil mínima de 48dp.
class AccionesItemCierre extends StatelessWidget {
  final String? monto;
  final Color? montoColor;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  const AccionesItemCierre({
    super.key,
    this.monto,
    this.montoColor,
    required this.onEditar,
    required this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (monto != null)
          Text(monto!, style: TextStyle(fontSize: 14, color: montoColor)),
        if (monto != null) const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.edit, size: 20),
          onPressed: onEditar,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Editar',
        ),
        IconButton(
          icon: const Icon(Icons.delete, size: 20),
          onPressed: onEliminar,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Eliminar',
        ),
      ],
    );
  }
}

/// Sección expandible reutilizable para los formularios de alta.
class SeccionFormularioCierre extends StatelessWidget {
  final String clave;
  final String titulo;
  final IconData icono;
  final bool expandidoInicialmente;
  final ValueChanged<bool> onExpansionChanged;
  final List<Widget> children;
  final Widget? trailing;

  const SeccionFormularioCierre({
    super.key,
    required this.clave,
    required this.titulo,
    required this.icono,
    required this.expandidoInicialmente,
    required this.onExpansionChanged,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        key: ValueKey(clave),
        initiallyExpanded: expandidoInicialmente,
        onExpansionChanged: onExpansionChanged,
        leading: Icon(icono, size: 20),
        title: Semantics(
          header: true,
          child: Text(titulo,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ),
        trailing: trailing,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

/// Campo de texto uniforme con etiqueta y formato accesible.
class CampoFormularioCierre extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;
  final String? helperText;
  final String? prefixText;

  const CampoFormularioCierre({
    super.key,
    required this.controller,
    this.focusNode,
    required this.label,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.onSubmitted,
    this.helperText,
    this.prefixText,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        helperStyle: const TextStyle(fontSize: 14),
        isDense: true,
        border: const OutlineInputBorder(),
        prefixText: prefixText,
      ),
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      style: const TextStyle(fontSize: 14),
      onSubmitted: onSubmitted,
    );
  }
}

/// Botón de alta a ancho completo.
class BotonAgregarCierre extends StatelessWidget {
  final VoidCallback onPressed;

  const BotonAgregarCierre({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        child: const Text('Agregar', style: TextStyle(fontSize: 14)),
      ),
    );
  }
}

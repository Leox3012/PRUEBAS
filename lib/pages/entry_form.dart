import 'package:flutter/material.dart';
import '../models/entry.dart';
import '../styles/app_styles.dart';

typedef OnSaveCallback = Future<void> Function(String title, String content, String habitType, bool completed, int dateMs);

class EntryForm extends StatefulWidget {
  final Entry? entry;
  final OnSaveCallback onSave;

  const EntryForm({super.key, this.entry, required this.onSave});

  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  String _habitType = 'General';
  bool _completed = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.entry?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.entry?.content ?? '');
    _habitType = widget.entry?.habitType ?? 'General';
    _completed = widget.entry?.completed ?? false;
    if (widget.entry != null) {
      _selectedDate = DateTime.fromMillisecondsSinceEpoch(widget.entry!.date);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  int _midnightMs(DateTime dt) {
    final d = DateTime(dt.year, dt.month, dt.day);
    return d.millisecondsSinceEpoch;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.entry != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar hábito' : 'Nuevo hábito'),
        backgroundColor: AppStyles.mint,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Título
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Título (ej: Caminar)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Título requerido' : null,
              ),
              const SizedBox(height: 12),

              // Tipo de hábito (simple dropdown)
              DropdownButtonFormField<String>(
                value: _habitType,
                items: ['General', 'Ejercicio', 'Agua', 'Meditación', 'Sueño', 'Alimentación']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _habitType = v ?? 'General'),
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Tipo de hábito'),
              ),
              const SizedBox(height: 12),

              // Contenido
              TextFormField(
                controller: _contentCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Notas',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),

              // Fecha
              Row(
                children: [
                  Text('Fecha: ${_selectedDate.toLocal().toString().split(' ')[0]}'),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) setState(() => _selectedDate = date);
                    },
                    child: const Text('Cambiar'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppStyles.mint),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Checkbox completed
              CheckboxListTile(
                value: _completed,
                onChanged: (v) => setState(() => _completed = v ?? false),
                title: const Text('¿Hecho?'),
              ),
              const SizedBox(height: 16),

              // Guardar
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: Text(isEditing ? 'Guardar cambios' : 'Crear hábito'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppStyles.mint),
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final dateMs = _midnightMs(_selectedDate);
                      await widget.onSave(_titleCtrl.text.trim(), _contentCtrl.text.trim(), _habitType, _completed, dateMs);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'dart:math';
import '../db/db_helper.dart';
import '../models/entry.dart';
import '../styles/app_styles.dart';
import 'entry_form.dart';

class EntriesPage extends StatefulWidget {
  const EntriesPage({super.key});

  @override
  State<EntriesPage> createState() => _EntriesPageState();
}

class _EntriesPageState extends State<EntriesPage> {
  final DBHelper db = DBHelper();
  List<Entry> entries = [];
  DateTime selectedDay = DateTime.now();
  int streak = 0;
  Map<int, int> weeklySummary = {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    await _loadEntriesFor(selectedDay);
    await _loadStats();
  }

  Future<void> _loadEntriesFor(DateTime day) async {
    final ms = DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final data = await db.getEntriesByDate(ms);
    setState(() {
      entries = data;
    });
  }

  Future<void> _loadStats() async {
    final todayMid = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final from = todayMid.subtract(const Duration(days: 6)).millisecondsSinceEpoch;
    final to = todayMid.millisecondsSinceEpoch;
    final summary = await db.getWeeklySummary(fromMidnightMs: from, toMidnightMs: to);
    final s = await db.getStreak();
    setState(() {
      weeklySummary = summary;
      streak = s;
    });
  }

  void _onAdd() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EntryForm(
          onSave: (title, content, habitType, completed, dateMs) async {
            await db.insertEntry(Entry(title: title, content: content, habitType: habitType, completed: completed, date: dateMs));
            await _loadAll();
          },
        ),
      ),
    );
  }

  void _onEdit(Entry e) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EntryForm(
          entry: e,
          onSave: (title, content, habitType, completed, dateMs) async {
            await db.updateEntry(
              e.copyWith(title: title, content: content, habitType: habitType, completed: completed, date: dateMs),
            );
            await _loadAll();
          },
        ),
      ),
    );
  }

  Future<void> _toggleCompleted(Entry e) async {
    await db.toggleCompleted(e.id!, !e.completed);
    // microinteraction: haptic/vibration could ir aquí si se desea (añadir package)
    await _loadAll();
  }

  Future<void> _delete(int id) async {
    await db.deleteEntry(id);
    await _loadAll();
  }

  Widget _buildHorizontalDates() {
    final days = List.generate(7, (i) => DateTime.now().subtract(Duration(days: 6 - i)));
    return SizedBox(
      height: 72,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        itemBuilder: (context, index) {
          final d = days[index];
          final ms = DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
          final isSelected = DateTime(selectedDay.year, selectedDay.month, selectedDay.day) == DateTime(d.year, d.month, d.day);
          final completedCount = weeklySummary[ms] ?? 0;
          return GestureDetector(
            onTap: () async {
              setState(() => selectedDay = d);
              await _loadEntriesFor(d);
            },
            child: Container(
              width: 96,
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? AppStyles.mint : AppStyles.cardBg,
                borderRadius: BorderRadius.circular(12),
                boxShadow: isSelected ? [BoxShadow(color: AppStyles.mint.withOpacity(0.2), blurRadius: 8)] : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${d.day}/${d.month}', style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black87)),
                  const SizedBox(height: 4),
                  Text(
                    '$completedCount ✓',
                    style: TextStyle(fontSize: 12, color: isSelected ? Colors.white70 : Colors.black54),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  double _todayProgress() {
    if (entries.isEmpty) return 0.0;
    final total = entries.length;
    final done = entries.where((e) => e.completed).length;
    return total == 0 ? 0 : (done / total);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diario de Salud'),
        backgroundColor: AppStyles.mint,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadAll,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // Stats: streak y progreso
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Racha (dias)', style: TextStyle(fontSize: 12, color: Colors.black54)),
                    Text('$streak', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Progreso hoy', style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: _todayProgress(),
                        minHeight: 10,
                        backgroundColor: AppStyles.progressBg,
                        valueColor: AlwaysStoppedAnimation<Color>(AppStyles.mint),
                      ),
                      const SizedBox(height: 6),
                      Text('${(_todayProgress() * 100).round()}% completado', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                )
              ],
            ),
            const SizedBox(height: 12),

            // Fechas
            _buildHorizontalDates(),
            const SizedBox(height: 8),

            // Lista de entradas para la fecha seleccionada
            entries.isEmpty
                ? Center(
                    child: Column(
                      children: const [
                        SizedBox(height: 48),
                        Icon(Icons.calendar_today_outlined, size: 48, color: Colors.black26),
                        SizedBox(height: 12),
                        Text('No hay hábitos registrados para este día', style: TextStyle(color: Colors.black45)),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final e = entries[index];
                      return Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        color: AppStyles.cardBg,
                        child: ListTile(
                          onTap: () => _onEdit(e),
                          title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(e.content, maxLines: 2, overflow: TextOverflow.ellipsis),
                          leading: Checkbox(
                            value: e.completed,
                            onChanged: (_) => _toggleCompleted(e),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(e.id!),
                            color: AppStyles.delete,
                          ),
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 60),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onAdd,
        backgroundColor: AppStyles.mint,
        child: const Icon(Icons.add),
      ),
    );
  }
}
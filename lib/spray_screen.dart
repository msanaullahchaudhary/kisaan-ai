// =====================================================================
// spray_screen.dart
// PURPOSE: Spray diary with a "safe to harvest" countdown.
//
// Every pesticide label says how many days to wait after spraying
// before the fruit can be picked (the "waiting days" or pre-harvest
// interval). The farmer writes down each spray here:
//   product name, spray date, waiting days, plant (optional), notes
// and the app shows:
//   - "Safe to harvest" in green when the waiting days are over
//   - "Wait N more days (until 28/12)" in orange before that
// It also sets a notification for the morning of the safe day.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'history_db.dart';
import 'reminders.dart';
import 'strings.dart';

class SprayScreen extends StatefulWidget {
  const SprayScreen({super.key});

  @override
  State<SprayScreen> createState() => _SprayScreenState();
}

class _SprayScreenState extends State<SprayScreen> {
  List<Spray> sprays = [];
  List<Plant> plants = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await HistoryDb.sprays();
    final p = await HistoryDb.plants();
    setState(() {
      sprays = s;
      plants = p;
    });
  }

  String _date(DateTime t) => '${t.day}/${t.month}/${t.year}';

  // The "Add spray" form, shown in a pop-up box
  Future<void> _addSpray() async {
    final lang = language.value;
    final productBox = TextEditingController();
    final daysBox = TextEditingController();
    final notesBox = TextEditingController();
    DateTime date = DateTime.now();
    int? plantId;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setBoxState) => AlertDialog(
          title: Text(tr('addSpray', lang)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: productBox, decoration: InputDecoration(labelText: tr('product', lang))),
                const SizedBox(height: 10),
                TextField(
                  controller: daysBox,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: tr('waitingDays', lang), helperText: tr('waitingHelp', lang)),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Text('${tr('sprayDate', lang)}: ${_date(date)}')),
                  TextButton(
                    child: Text(tr('change', lang)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setBoxState(() => date = picked);
                    },
                  ),
                ]),
                // Optional: which plant was sprayed
                if (plants.isNotEmpty)
                  DropdownButton<int?>(
                    isExpanded: true,
                    value: plantId,
                    hint: Text(tr('choosePlant', lang)),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(tr('noPlant', lang))),
                      for (final pl in plants) DropdownMenuItem<int?>(value: pl.id, child: Text(pl.name)),
                    ],
                    onChanged: (v) => setBoxState(() => plantId = v),
                  ),
                TextField(controller: notesBox, decoration: InputDecoration(labelText: tr('notes', lang))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('cancel', lang))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('save', lang))),
          ],
        ),
      ),
    );

    final days = int.tryParse(daysBox.text.trim());
    if (saved != true || productBox.text.trim().isEmpty || days == null) return;

    // Save, then set the "safe to harvest" notification
    final id = await HistoryDb.addSpray(productBox.text.trim(), date, days, plantId, notesBox.text.trim());
    final safe = DateTime(date.year, date.month, date.day).add(Duration(days: days));
    await scheduleHarvestSafe(id, safe, tr('safeTitle', lang), '${tr('safeBody', lang)} ${productBox.text.trim()}');
    _load();
  }

  Future<void> _delete(Spray s) async {
    await HistoryDb.deleteSpray(s.id);
    await cancelHarvestSafe(s.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('sprayDiary', lang))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSpray,
        icon: const Icon(Icons.add),
        label: Text(tr('addSpray', lang)),
      ),
      body: sprays.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(tr('noSprays', lang))))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: sprays.length,
              itemBuilder: (context, i) => _sprayCard(sprays[i], lang),
            ),
    );
  }

  Widget _sprayCard(Spray s, String lang) {
    final safe = s.daysLeft == 0;
    final plantName = plants.where((p) => p.id == s.plantId).map((p) => p.name).join();
    return Dismissible(
      key: ValueKey(s.id),
      onDismissed: (_) => _delete(s), // swipe to delete
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: safe ? Colors.green.shade100 : Colors.orange.shade100,
            child: Icon(safe ? Icons.check : Icons.hourglass_top, color: safe ? Colors.green : Colors.orange.shade800),
          ),
          title: Text(s.product, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
            '${tr('sprayDate', lang)}: ${_date(s.date)}'
            '${plantName.isEmpty ? '' : '  ·  $plantName'}\n'
            '${safe ? tr('safeNow', lang) : '${tr('waitMore', lang)} ${s.daysLeft} ${tr('days', lang)} (${_date(s.safeDate)})'}'
            '${s.notes.isEmpty ? '' : '\n${s.notes}'}',
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}

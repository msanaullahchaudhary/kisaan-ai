// =====================================================================
// plants_screen.dart
// PURPOSE: "My plants" - the list of the farmer's saved plants.
//          Tap a plant to open it (plant_screen.dart).
//          Tap "Add plant" to save a new one: name, place, planting date.
//          The planting date lets the app show the plant's age.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'history_db.dart';
import 'plant_screen.dart';
import 'strings.dart';

class PlantsScreen extends StatefulWidget {
  const PlantsScreen({super.key});

  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

class _PlantsScreenState extends State<PlantsScreen> {
  List<Plant> plants = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await HistoryDb.plants();
    setState(() => plants = list);
  }

  // The "Add plant" form, shown in a pop-up box
  Future<void> _addPlant() async {
    final lang = language.value;
    final nameBox = TextEditingController();
    final placeBox = TextEditingController();
    DateTime planted = DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        // StatefulBuilder lets the date text update inside the pop-up
        builder: (dialogContext, setBoxState) => AlertDialog(
          title: Text(tr('addPlant', lang)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameBox, decoration: InputDecoration(labelText: tr('plantName', lang))),
              TextField(controller: placeBox, decoration: InputDecoration(labelText: tr('place', lang))),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Text('${tr('plantedOn', lang)}: ${planted.day}/${planted.month}/${planted.year}')),
                TextButton(
                  child: Text(tr('change', lang)),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: dialogContext,
                      initialDate: planted,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setBoxState(() => planted = picked);
                  },
                ),
              ]),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tr('cancel', lang))),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(tr('save', lang))),
          ],
        ),
      ),
    );

    // Save only if the farmer tapped Save and typed a name
    if (saved == true && nameBox.text.trim().isNotEmpty) {
      await HistoryDb.addPlant(nameBox.text.trim(), planted, placeBox.text.trim());
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('myPlants', lang))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPlant,
        icon: const Icon(Icons.add),
        label: Text(tr('addPlant', lang)),
      ),
      body: plants.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(tr('noPlants', lang))))
          : ListView.builder(
              itemCount: plants.length,
              itemBuilder: (context, i) {
                final plant = plants[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_florist, color: Color(0xFF2E7D32), size: 36),
                    title: Text(plant.name, style: const TextStyle(fontSize: 18)),
                    subtitle: Text('${tr('age', lang)}: ${plant.ageDays} ${tr('days', lang)}'
                        '${plant.place.isEmpty ? '' : '  ·  ${plant.place}'}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => PlantScreen(plant: plant)));
                      _load(); // the plant may have been deleted
                    },
                  ),
                );
              },
            ),
    );
  }
}

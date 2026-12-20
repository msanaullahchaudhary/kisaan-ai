// =====================================================================
// fertilizer_screen.dart
// PURPOSE: Fertilizer calculator. Turns a nutrient dose (kg of N, P2O5
//          and K2O per acre) into bags of fertilizer for the farmer's
//          field size.
//
// Fertilizers used (common in Pakistan, 50 kg bags):
//   DAP  = 18% N and 46% P2O5
//   Urea = 46% N
//   SOP  = 50% K2O (sulphate of potash)
//
// Steps:
//   1. DAP needed  = P2O5 / 0.46          (DAP gives all the phosphorus)
//   2. N from DAP  = DAP x 0.18
//   3. Urea needed = (N - N from DAP) / 0.46
//   4. SOP needed  = K2O / 0.50
//   5. Multiply by the field size and divide by 50 to get bags
//
// Starting dose: 120-75-60 kg per hectare, a general textbook dose for
// tomato, which is about 49-30-24 kg per acre (1 hectare = 2.471 acres).
// The farmer should replace it with the dose from a soil test or the
// agriculture officer. 1 acre = 8 kanal.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'strings.dart';

class FertilizerScreen extends StatefulWidget {
  const FertilizerScreen({super.key});

  @override
  State<FertilizerScreen> createState() => _FertilizerScreenState();
}

class _FertilizerScreenState extends State<FertilizerScreen> {
  final sizeBox = TextEditingController(text: '1');
  final nBox = TextEditingController(text: '49');
  final pBox = TextEditingController(text: '30');
  final kBox = TextEditingController(text: '24');
  bool inKanal = false; // false = acres, true = kanal

  // Results in bags (null until "Calculate" is tapped)
  double? dapBags, ureaBags, sopBags;

  // Read a number from a text box; empty or wrong text counts as 0
  double _num(TextEditingController box) => double.tryParse(box.text.trim()) ?? 0;

  void _calculate() {
    // Field size in acres
    double acres = _num(sizeBox);
    if (inKanal) acres = acres / 8;

    final n = _num(nBox), phos = _num(pBox), k = _num(kBox);

    // Steps 1-4: kg per acre of each fertilizer
    final dapKg = phos / 0.46;
    final nFromDap = dapKg * 0.18;
    double ureaKg = (n - nFromDap) / 0.46;
    if (ureaKg < 0) ureaKg = 0; // DAP already gave enough nitrogen
    final sopKg = k / 0.50;

    // Step 5: whole field, in 50 kg bags
    setState(() {
      dapBags = dapKg * acres / 50;
      ureaBags = ureaKg * acres / 50;
      sopBags = sopKg * acres / 50;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('fertilizer', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Field size and unit
          Text(tr('fieldSize', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          Row(children: [
            Expanded(child: _numberBox(sizeBox, '')),
            const SizedBox(width: 12),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(tr('acre', lang))),
                ButtonSegment(value: true, label: Text(tr('kanal', lang))),
              ],
              selected: {inKanal},
              onSelectionChanged: (s) => setState(() => inKanal = s.first),
            ),
          ]),
          const SizedBox(height: 16),

          // Nutrient dose per acre
          Text(tr('doseTitle', lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          _numberBox(nBox, tr('nitrogen', lang)),
          _numberBox(pBox, tr('phosphorus', lang)),
          _numberBox(kBox, tr('potash', lang)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _calculate, child: Text(tr('calculate', lang))),

          // Results
          if (dapBags != null) ...[
            const SizedBox(height: 16),
            Text(tr('youNeed', lang), style: const TextStyle(fontSize: 18)),
            _resultRow('DAP', dapBags!, lang),
            _resultRow('Urea', ureaBags!, lang),
            _resultRow('SOP', sopBags!, lang),
            const SizedBox(height: 8),
            Text(tr('splitN', lang)),
          ],

          const SizedBox(height: 16),
          Card(
            color: Colors.amber.shade50,
            child: Padding(padding: const EdgeInsets.all(12), child: Text(tr('fertNote', lang))),
          ),
        ],
      ),
    );
  }

  Widget _numberBox(TextEditingController box, String label) {
    return TextField(
      controller: box,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label.isEmpty ? null : label),
    );
  }

  Widget _resultRow(String fertilizer, double bags, String lang) {
    return Card(
      child: ListTile(
        title: Text(fertilizer, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        trailing: Text('${bags.toStringAsFixed(1)} ${tr('bags', lang)}', style: const TextStyle(fontSize: 18)),
      ),
    );
  }
}

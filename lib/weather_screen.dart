// =====================================================================
// weather_screen.dart
// PURPOSE: Disease risk from the weather forecast (NEEDS INTERNET).
//
// The farmer picks their city. The app downloads the next 7 days of
// hourly temperature and humidity, plus daily rain, from Open-Meteo
// (a free weather service, no key needed) and gives each day a simple
// risk level for blight.
//
// Simple rules (a guide, not a guarantee):
//   Late blight likes cool, very humid weather. We use the idea of the
//   "Smith Period" used for potato and tomato late blight in the UK:
//     a day with minimum temperature 10 C or more AND at least 11 hours
//     with humidity 90% or more.
//       -> two such days in a row = HIGH risk
//       -> one such day           = MEDIUM risk
//   Early blight likes warm, wet weather:
//     average temperature 24-29 C with rain or 8+ very humid hours
//       -> MEDIUM risk
//   Otherwise -> LOW risk.
//
// Package: http (downloads the forecast).
// =====================================================================
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'strings.dart';

// Main tomato-growing cities with their map position (latitude, longitude)
const Map<String, List<double>> cities = {
  'Lahore': [31.55, 74.34],
  'Islamabad / Rawalpindi': [33.68, 73.05],
  'Karachi': [24.86, 67.01],
  'Peshawar': [34.01, 71.58],
  'Quetta': [30.18, 66.98],
  'Multan': [30.20, 71.47],
  'Faisalabad': [31.42, 73.08],
  'Hyderabad': [25.40, 68.37],
  'Sukkur': [27.70, 68.86],
  'Bahawalpur': [29.40, 71.68],
  'Swat (Mingora)': [34.77, 72.36],
};

// One day of the forecast with its risk
class DayRisk {
  final DateTime date;
  final double minTemp, maxTemp, meanTemp, rain;
  final int humidHours; // hours with humidity 90% or more
  String risk = 'low';  // 'low', 'medium' or 'high'
  String reason = '';   // which disease the risk is for

  DayRisk(this.date, this.minTemp, this.maxTemp, this.meanTemp, this.rain, this.humidHours);

  // Smith Period day: min temp 10 C or more and 11+ very humid hours
  bool get smithDay => minTemp >= 10 && humidHours >= 11;
}

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  String city = 'Islamabad / Rawalpindi';
  List<DayRisk> days = [];
  bool loading = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  // Use the city chosen last time, then download
  Future<void> _start() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('city');
    if (saved != null && cities.containsKey(saved)) city = saved;
    _download();
  }

  Future<void> _download() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final pos = cities[city]!;
      final url = Uri.parse('https://api.open-meteo.com/v1/forecast'
          '?latitude=${pos[0]}&longitude=${pos[1]}'
          '&hourly=temperature_2m,relative_humidity_2m'
          '&daily=precipitation_sum'
          '&forecast_days=7&timezone=auto');
      final response = await http.get(url).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');
      setState(() => days = _work(jsonDecode(response.body)));
    } catch (_) {
      setState(() => failed = true); // no internet or the service is down
    }
    setState(() => loading = false);
  }

  // Turn the hourly numbers into one row per day, then give each a risk
  List<DayRisk> _work(Map<String, dynamic> data) {
    final times = List<String>.from(data['hourly']['time']);
    final temps = List<num?>.from(data['hourly']['temperature_2m']);
    final hums = List<num?>.from(data['hourly']['relative_humidity_2m']);
    final dayDates = List<String>.from(data['daily']['time']);
    final rains = List<num?>.from(data['daily']['precipitation_sum']);

    final result = <DayRisk>[];
    for (int d = 0; d < dayDates.length; d++) {
      // All hours of this day ("2026-12-20T13:00" starts with "2026-12-20")
      final dayTemps = <double>[];
      int humid = 0;
      for (int h = 0; h < times.length; h++) {
        if (!times[h].startsWith(dayDates[d])) continue;
        if (temps[h] != null) dayTemps.add(temps[h]!.toDouble());
        if ((hums[h] ?? 0) >= 90) humid++;
      }
      if (dayTemps.isEmpty) continue;
      final minT = dayTemps.reduce((a, b) => a < b ? a : b);
      final maxT = dayTemps.reduce((a, b) => a > b ? a : b);
      final meanT = dayTemps.reduce((a, b) => a + b) / dayTemps.length;
      result.add(DayRisk(DateTime.parse(dayDates[d]), minT, maxT, meanT, (rains[d] ?? 0).toDouble(), humid));
    }

    // Give each day its risk (see the rules at the top of this file)
    for (int i = 0; i < result.length; i++) {
      final day = result[i];
      final prevSmith = i > 0 && result[i - 1].smithDay;
      if (day.smithDay && prevSmith) {
        day.risk = 'high';
        day.reason = 'lateBlight';
      } else if (day.smithDay) {
        day.risk = 'medium';
        day.reason = 'lateBlight';
      } else if (day.meanTemp >= 24 && day.meanTemp <= 29 && (day.rain > 0 || day.humidHours >= 8)) {
        day.risk = 'medium';
        day.reason = 'earlyBlight';
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('weatherRisk', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // City chooser
          DropdownButtonFormField<String>(
            initialValue: city,
            decoration: InputDecoration(labelText: tr('yourCity', lang)),
            items: [for (final c in cities.keys) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (c) async {
              if (c == null) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('city', c);
              setState(() => city = c);
              _download();
            },
          ),
          const SizedBox(height: 12),
          if (loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
          if (failed && !loading)
            Card(
              color: Colors.orange.shade50,
              child: ListTile(
                leading: const Icon(Icons.wifi_off),
                title: Text(tr('noInternetWeather', lang)),
                trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: _download),
              ),
            ),
          if (!loading && !failed) for (final d in days) _dayCard(d, lang),
          const SizedBox(height: 8),
          Text(tr('weatherNote', lang), style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _dayCard(DayRisk d, String lang) {
    final colour = d.risk == 'high' ? Colors.red : (d.risk == 'medium' ? Colors.orange.shade800 : Colors.green);
    final riskText = tr(d.risk == 'high' ? 'riskHigh' : (d.risk == 'medium' ? 'riskMedium' : 'riskLow'), lang);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colour.withValues(alpha: 0.15),
          child: Icon(d.risk == 'low' ? Icons.wb_sunny : Icons.warning_rounded, color: colour),
        ),
        title: Text('${d.date.day}/${d.date.month}  ·  $riskText${d.reason.isEmpty ? '' : ' (${tr(d.reason, lang)})'}',
            style: TextStyle(color: colour, fontWeight: FontWeight.bold)),
        subtitle: Text('${d.minTemp.round()}–${d.maxTemp.round()} °C  ·  '
            '${tr('humidHours', lang)}: ${d.humidHours}  ·  ${tr('rain', lang)}: ${d.rain.toStringAsFixed(1)} mm'),
      ),
    );
  }
}

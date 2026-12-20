// =====================================================================
// chat_screen.dart
// PURPOSE: "Ask Kisaan bot" - an offline helper that answers farmers'
//          questions in Urdu or English.
//
// What it can do:
//   - Greet the farmer by the name they signed in with
//   - Answer common questions (assets/faq.json)
//   - For every disease: what it is, the TREATMENT, the PRECAUTIONS and
//     a safety note, with an example photo so the farmer can see it
//   - "My last result": explain the farmer's most recent scan with its
//     treatment and precautions
//
// How it finds an answer (simple keyword matching, no internet):
//   1. Every FAQ question and every disease has a list of keywords.
//   2. Count how many keywords appear in the farmer's message.
//   3. The question with the most matches wins. If nothing matches, the
//      bot says it does not know and suggests the agriculture officer.
// =====================================================================
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'auth.dart';
import 'history_db.dart';
import 'severity.dart';
import 'strings.dart';
import 'voice.dart';

// One question the bot can answer
class BotAnswer {
  final List<String> keywords;        // English and Urdu keywords together
  final Map<String, String> question; // {'en': ..., 'ur': ...}
  final Map<String, String> answer;   // {'en': ..., 'ur': ...}
  final String? label;                // disease label, to show its example photo
  BotAnswer(this.keywords, this.question, this.answer, {this.label});
}

// Words that appear in many disease names, so they are not useful keywords
const _commonWords = {'tomato', 'leaf', 'healthy', 'کے', 'پتوں', 'پتا', 'صحت', 'مند'};

// Words that mean "tell me about my last scan"
const _lastResultWords = ['last result', 'my result', 'last scan', 'my scan', 'میرا آخری', 'آخری نتیجہ', 'میرا نتیجہ'];

// Full advice text for one disease: about, treatment, precautions, safety
String diseaseText(String label, String lang) {
  final a = advice[label][lang];
  final parts = <String>[
    '${a['name']}: ${a['about']}',
    '${tr('treatment', lang)}:\n• ${List<String>.from(a['treatment']).join('\n• ')}',
    '${tr('prevention', lang)}:\n• ${List<String>.from(a['prevention']).join('\n• ')}',
  ];
  if (label != 'Healthy') parts.add(tr('safety', lang));
  return parts.join('\n\n');
}

// Build the full list of answers: FAQ file + one per disease
List<BotAnswer> buildAnswers() {
  final list = <BotAnswer>[];

  // Part 1: the FAQ file
  for (final f in faq) {
    list.add(BotAnswer(
      [...List<String>.from(f['kw_en']), ...List<String>.from(f['kw_ur'])],
      {'en': f['q_en'], 'ur': f['q_ur']},
      {'en': f['a_en'], 'ur': f['a_ur']},
    ));
  }

  // Part 2: one answer per disease, made from advice.json
  advice.forEach((label, value) {
    if (label == 'Healthy') return;
    // Keywords = words of the English and Urdu names, minus common words
    final words = '${value['en']['name']} ${value['ur']['name']} ${label.replaceAll('_', ' ')}'
        .toLowerCase()
        .replaceAll(RegExp(r'[()]'), ' ')
        .split(' ')
        .where((w) => w.length > 1 && !_commonWords.contains(w))
        .toSet()
        .toList();
    list.add(BotAnswer(
      words,
      {'en': value['en']['name'], 'ur': value['ur']['name']},
      {'en': diseaseText(label, 'en'), 'ur': diseaseText(label, 'ur')},
      label: label,
    ));
  });
  return list;
}

// Find the best answer for a message, or null if nothing matches
BotAnswer? findAnswer(String message, List<BotAnswer> answers) {
  // Spaces around the text let us match whole words or word beginnings:
  // the keyword "water" matches "water" and "watering" but not "dishwater".
  final text = ' ${message.toLowerCase()} ';
  BotAnswer? best;
  int bestScore = 0;
  for (final a in answers) {
    int score = 0;
    for (final k in a.keywords) {
      if (text.contains(' ${k.toLowerCase()}')) score++;
    }
    if (score > bestScore) {
      bestScore = score;
      best = a;
    }
  }
  return best;
}

// One chat bubble
class _Message {
  final String text;
  final bool fromFarmer;
  final String? imageAsset; // example photo shown under a bot answer
  _Message(this.text, this.fromFarmer, {this.imageAsset});
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<BotAnswer> answers = buildAnswers();
  final List<_Message> messages = [];
  final inputBox = TextEditingController();
  final scroller = ScrollController();

  @override
  void initState() {
    super.initState();
    _greet();
  }

  // "Assalam-o-Alaikum, <name>! Ask me about ..."
  Future<void> _greet() async {
    final lang = language.value;
    final profile = await loadProfile();
    final hello = profile.name.isEmpty ? tr('hello', lang) : '${tr('hello', lang)}, ${profile.name}';
    setState(() => messages.add(_Message('$hello! ${tr('botHello', lang)}', false)));
  }

  // Answer about the farmer's most recent scan
  Future<_Message> _lastResultAnswer(String lang) async {
    final scans = await HistoryDb.all(); // newest first
    if (scans.isEmpty) return _Message(tr('noScansYet', lang), false);
    final last = scans.first;
    if (!advice.containsKey(last.label)) return _Message(tr('lastNotSure', lang), false);

    final t = last.time;
    final level = severityOf(last.label, last.area);
    final header = '${tr('lastResultIntro', lang)} (${t.day}/${t.month}/${t.year}): '
        '${advice[last.label][lang]['name']}'
        '${last.label == 'Healthy' ? '' : ', ${tr('severity', lang)}: ${tr(severityKey(level), lang)}'}.';
    return _Message('$header\n\n${diseaseText(last.label, lang)}', false,
        imageAsset: 'assets/examples/${last.label}_1.jpg');
  }

  // The farmer sends a message: add it, find the answer, add the answer
  Future<void> _send(String text) async {
    final lang = language.value;
    if (text.trim().isEmpty) return;
    setState(() => messages.add(_Message(text.trim(), true)));
    inputBox.clear();

    _Message reply;
    final lower = text.toLowerCase();
    if (_lastResultWords.any((w) => lower.contains(w)) || text.trim() == tr('lastResult', lang)) {
      reply = await _lastResultAnswer(lang);
    } else {
      final found = findAnswer(text, answers);
      reply = _Message(
        found?.answer[lang] ?? tr('botUnknown', lang),
        false,
        imageAsset: found?.label == null ? null : 'assets/examples/${found!.label}_1.jpg',
      );
    }
    setState(() => messages.add(reply));

    // Scroll to the newest message after the screen is redrawn
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroller.hasClients) scroller.jumpTo(scroller.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = language.value;
    // Quick buttons: "My last result" first, then some FAQ questions and diseases
    final quick = <String>[
      tr('lastResult', lang),
      ...answers.where((a) => a.question['en'] != 'Hello').take(6).map((a) => a.question[lang]!),
      ...answers.where((a) => a.label != null).map((a) => a.question[lang]!),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(tr('askBot', lang))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(tr('botNote', lang), style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
          ),
          // The conversation
          Expanded(
            child: ListView.builder(
              controller: scroller,
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (context, i) => _bubble(messages[i], lang),
            ),
          ),
          // Quick-question buttons (scroll sideways)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final q in quick)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(label: Text(q), onPressed: () => _send(q)),
                  ),
              ],
            ),
          ),
          // Typing box and send button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: inputBox,
                    decoration: InputDecoration(hintText: tr('typeQuestion', lang)),
                    onSubmitted: _send,
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: () => _send(inputBox.text)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // Farmer messages on one side in green, bot messages on the other.
  // A bot message can show an example photo, and has a speaker button.
  Widget _bubble(_Message m, String lang) {
    return Align(
      alignment: m.fromFarmer ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: m.fromFarmer ? Colors.green.shade100 : Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.imageAsset != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(m.imageAsset!, height: 140, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
            ],
            Text(m.text),
            if (!m.fromFarmer)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  icon: const Icon(Icons.volume_up, size: 20),
                  onPressed: () async {
                    final ok = await speak(m.text, lang);
                    if (!ok && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('noVoice', lang))));
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

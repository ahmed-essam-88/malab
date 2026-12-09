import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String appName = 'MALAB';
const String appTagline = 'Scoreboard and match clock';
const String appDesc = 'Two teams, a running clock, and score buttons for one, two and three points. For a game in the street, the yard or the living room.';
const String appDescAr = 'فريقين وساعة شغالة وزرار نقاط بواحد واتنين وتلاتة. لأي ماتش في الشارع أو الحوش أو الصالة.';
const String developer = 'احمد عصام محمد توفيق حسن';
const Color seed = Color(0xFF4CC9F0);

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true, brightness: Brightness.dark),
        home: const HomePage(),
      );
}

/// Tiny JSON store on the device. Nothing leaves the phone.
class Store {
  static Future<List<Map<String, dynamic>>> load(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> save(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  static Future<String> getStr(String key, [String fallback = '']) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? fallback;
  }

  static Future<void> setStr(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}

void showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(appName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(appDesc),
            const SizedBox(height: 10),
            Text(appDescAr, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.7)),
            const Divider(height: 26),
            const Text('DEVELOPER', style: TextStyle(fontSize: 11, letterSpacing: 1.4)),
            const SizedBox(height: 4),
            const Text(developer, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Free, works offline, no account, no ads.', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      actions: <Widget>[TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close'))],
    ),
  );
}

Widget panel(String title, Widget child, {String? note}) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            child,
            if (note != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(fontSize: 12, color: Colors.white60)),
            ],
          ],
        ),
      ),
    );

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
int a = 0;
int b = 0;
int seconds = 0;
bool running = false;
String teamA = 'Team A';
String teamB = 'Team B';
static const String storeKey = 'malab_names';

@override
void initState() {
  super.initState();
  _load();
}

Future<void> _load() async {
  final String n = await Store.getStr(storeKey, 'Team A|Team B');
  final List<String> parts = n.split('|');
  setState(() {
    if (parts.length == 2) {
      teamA = parts[0];
      teamB = parts[1];
    }
  });
}

void _tick() {
  if (!running) return;
  Future<void>.delayed(const Duration(seconds: 1), () {
    if (!mounted) return;
    setState(() => seconds += 1);
    _tick();
  });
}

Future<void> _rename() async {
  final TextEditingController x = TextEditingController(text: teamA);
  final TextEditingController y = TextEditingController(text: teamB);
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Team names'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(controller: x, decoration: const InputDecoration(labelText: 'First team')),
          const SizedBox(height: 8),
          TextField(controller: y, decoration: const InputDecoration(labelText: 'Second team')),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            setState(() {
              teamA = x.text.trim().isEmpty ? 'Team A' : x.text.trim();
              teamB = y.text.trim().isEmpty ? 'Team B' : y.text.trim();
            });
            await Store.setStr(storeKey, '$teamA|$teamB');
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

Widget _team(String name, int score, void Function(int) add) => Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: <Widget>[
            Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text('$score', style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w700)),
            Wrap(
              spacing: 6,
              children: <Widget>[
                for (final int v in <int>[1, 2, 3])
                  OutlinedButton(onPressed: () => add(v), child: Text('+$v')),
                TextButton(onPressed: () => add(-1), child: const Text('-1')),
              ],
            ),
          ],
        ),
      ),
    );

@override
Widget build(BuildContext context) {
  final String mm = (seconds ~/ 60).toString().padLeft(2, '0');
  final String ss = (seconds % 60).toString().padLeft(2, '0');
  return Scaffold(
    appBar: AppBar(
      title: const Text(appName),
      actions: <Widget>[
        IconButton(onPressed: _rename, icon: const Icon(Icons.edit_outlined)),
        IconButton(onPressed: () => showAbout(context), icon: const Icon(Icons.info_outline)),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.tonal(
                onPressed: () {
                  setState(() => running = !running);
                  if (running) _tick();
                },
                child: Text(running ? 'Pause  $mm:$ss' : 'Start  $mm:$ss'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => setState(() {
                seconds = 0;
                running = false;
              }),
              child: const Text('Reset clock'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _team(teamA, a, (int v) => setState(() => a = (a + v).clamp(0, 999).toInt())),
        const SizedBox(height: 10),
        _team(teamB, b, (int v) => setState(() => b = (b + v).clamp(0, 999).toInt())),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => setState(() {
            a = 0;
            b = 0;
            seconds = 0;
            running = false;
          }),
          child: const Text('New match'),
        ),
        const SizedBox(height: 10),
        const Text('Scores and the clock stay in memory while the app is open. Tap the pencil to name the teams.',
            style: TextStyle(fontSize: 12, color: Colors.white38)),
      ],
    ),
  );
}
}

// lib/quiz/quiz_page.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/registry.dart';
import '../asteroid_map_page.dart';

class QuizPage extends StatefulWidget {
  final StageMeta stage;
  const QuizPage({super.key, required this.stage});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late Future<List<_Q>> _loadFuture;
  final _rng = Random();

  // runtime state
  int _current = 0;
  int _score = 0;
  List<_Q> _picked = const [];

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadQuestions(widget.stage.id);
  }

  Future<List<_Q>> _loadQuestions(String id) async {
    // يحمّل الملف: assets/data/questions/<id>.json
    // مع fallback لو الاسم مختلف.
    final candidates = <String>[
      'assets/data/questions/$id.json',
      'assets/data/questions/${id.toLowerCase()}.json',
    ];

    String? raw;
    for (final path in candidates) {
      try {
        raw = await rootBundle.loadString(path);
        if (raw.isNotEmpty) break;
      } catch (_) {
        // جرّب اللي بعده
      }
    }
    if (raw == null) {
      // لو مش لاقي الملف، رجّع 5 أسئلة افتراضية تعليمية
      return _defaultQuestions();
    }

    final dynamic jsonData = json.decode(raw);
    final List<dynamic> arr = jsonData is List ? jsonData : (jsonData['questions'] as List? ?? const []);
    final all = arr.map<_Q>((e) => _Q.fromDynamic(e)).where((q) => q.question.trim().isNotEmpty).toList();

    // اختَر 5 عشوائي (أو المتاح)
    all.shuffle(_rng);
    final take = min(5, all.length);
    final picked = all.take(take).toList();

    for (final q in picked) {
      q.shuffleOptions(_rng);
    }
    _picked = picked;
    _current = 0;
    _score = 0;
    return picked;
  }

  List<_Q> _defaultQuestions() {
    final base = <_Q>[
      _Q('What is an asteroid?', ['A small rocky body orbiting the Sun', 'A type of star', 'A comet tail', 'A black hole'], 0),
      _Q('Where is the main asteroid belt?', ['Between Mars and Jupiter', 'Between Earth and Mars', 'Around the Sun’s poles', 'Beyond Neptune only'], 0),
      _Q('What do scientists learn from asteroids?', ['Early solar system material', 'Weather on Earth', 'Ocean tides', 'Human biology'], 0),
      _Q('What protects spacecraft from small dust?', ['Shields and careful navigation', 'Wings', 'Parachutes', 'Solar sails only'], 0),
      _Q('Which instrument measures composition?', ['Spectrometer', 'Altimeter', 'Thermometer', 'Speedometer'], 0),
      _Q('Safe navigation tip is to…', ['Plan path and adjust gently', 'Spin randomly', 'Turn off sensors', 'Ignore velocity'], 0),
    ];
    base.shuffle(_rng);
    final pick = base.take(5).toList();
    for (final q in pick) {
      q.shuffleOptions(_rng);
    }
    _picked = pick;
    _current = 0;
    _score = 0;
    return pick;
  }

  Future<void> _answer(int index) async {
    if (_current >= _picked.length) return;
    final q = _picked[_current];
    final correct = (index == q.correctIndex);

    if (correct) _score += 10;

    // آخر سؤال؟ انهي
    final isLast = _current == _picked.length - 1;
    if (isLast) {
      final passed = _score >= widget.stage.minScore;
      // لو نجح — سجّل النجاح (هيفتح الشارة + المرحلة التالية لو الميني-جيم متحقق)
      if (passed) {
        try {
          await Registry.of(context).setQuizPassed(context, widget.stage.id);
        } catch (_) {}
      }
      if (!mounted) return;
      _showResultDialog(passed);
      return;
    }

    // انتقل للسؤال التالي
    setState(() => _current++);
  }

  void _showResultDialog(bool passed) {
    final title = passed ? 'Great job!' : 'Almost there!';
    final msg = passed
        ? 'Score: $_score / ${_picked.length * 10}\nMinimum to pass: ${widget.stage.minScore}'
        : 'Score: $_score / ${_picked.length * 10}\nMinimum to pass: ${widget.stage.minScore}\nTry again!';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          if (!passed)
            TextButton(
              onPressed: () {
                Navigator.of(d).pop();
                _restartQuiz();
              },
              child: const Text('Retry Quiz'),
            ),
          TextButton(
            onPressed: () {
              Navigator.of(d).pop();
              // رجوع مضمون لخريطة الكويكبات
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AsteroidMapPage()),
                (route) => false,
              );
            },
            child: const Text('Back to Asteroids'),
          ),
          if (passed)
            TextButton(
              onPressed: () {
                Navigator.of(d).pop();
                _restartQuiz();
              },
              child: const Text('Play Again'),
            ),
        ],
      ),
    );
  }

  void _restartQuiz() {
    setState(() {
      _loadFuture = _loadQuestions(widget.stage.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Quiz - ${widget.stage.title}'),
        leading: BackButton(
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AsteroidMapPage()),
              (route) => false,
            );
          },
        ),
      ),
      body: FutureBuilder<List<_Q>>(
        future: _loadFuture,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final questions = snap.data ?? const <_Q>[];
          if (questions.isEmpty) {
            return _EmptyState(onBack: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const AsteroidMapPage()),
                (route) => false,
              );
            });
          }

          final q = questions[_current];
          final total = questions.length;
          final progress = (_current + 1) / total;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Progress + Score
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        backgroundColor: Colors.grey.shade300,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('${_current + 1}/$total'),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blueGrey.withOpacity(.2)),
                    ),
                    child: Text('Score: $_score   •   Min to pass: ${widget.stage.minScore}'),
                  ),
                ),

                const SizedBox(height: 16),
                // Question
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    q.question,
                    style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),

                // Options
                ...List.generate(q.options.length, (i) {
                  final text = q.options[i];
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: () => _answer(i),
                      child: Row(
                        children: [
                          CircleAvatar(radius: 12, child: Text(String.fromCharCode(65 + i))),
                          const SizedBox(width: 10),
                          Expanded(child: Text(text)),
                        ],
                      ),
                    ),
                  );
                }),

                const Spacer(),

                // Footer hint
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.withOpacity(.25)),
                  ),
                  child: const Text(
                    'Tip: Read carefully—some choices look similar!',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// -------- Models & helpers --------

class _Q {
  final String question;
  final List<String> options;
  int correctIndex;

  _Q(this.question, this.options, this.correctIndex);

  // Flexible parser to handle different JSON shapes:
  // {
  //   "question"/"q": "...",
  //   "options"/"choices"/"answers": ["a","b","c","d"],
  //   "correct"/"answer_index": 1
  // }  OR  {
  //   "q": "...", "answers": [{"text":"A","correct":true}, ...]
  // }  OR  {
  //   "q": "...", "options":["A","B","C","D"], "answer":"A"
  // }
  factory _Q.fromDynamic(dynamic d) {
    if (d is Map<String, dynamic>) {
      final qText = (d['question'] ?? d['q'] ?? '').toString();

      // case: answers as list of strings
      List<String>? opts = (d['options'] ?? d['choices'] ?? d['answers']) is List
          ? (List.castFrom((d['options'] ?? d['choices'] ?? d['answers']) as List)..map((e) => e.toString()))
              .map<String>((e) => e.toString())
              .toList()
          : null;

      // answers as objects with text/correct
      if (opts == null && d['answers'] is List) {
        final list = (d['answers'] as List);
        final txt = <String>[];
        int idx = 0, correct = 0;
        for (final a in list) {
          if (a is Map<String, dynamic>) {
            txt.add((a['text'] ?? a['t'] ?? a['value'] ?? '').toString());
            if ((a['correct'] == true) || (a['isCorrect'] == true)) {
              correct = idx;
            }
            idx++;
          }
        }
        return _Q(qText, txt, correct);
      }

      // if options present
      if (opts != null) {
        int correctIdx = 0;
        if (d['correct'] is int) correctIdx = d['correct'] as int;
        if (d['answer_index'] is int) correctIdx = d['answer_index'] as int;

        // if "answer" is a string -> find its index
        if (d['answer'] != null) {
          final ansStr = d['answer'].toString();
          final found = opts.indexWhere((e) => e.trim() == ansStr.trim());
          if (found != -1) correctIdx = found;
        }
        correctIdx = correctIdx.clamp(0, max(0, opts.length - 1));
        return _Q(qText, opts, correctIdx);
      }

      // last resort
      return _Q(qText, ['Yes', 'No', 'Not sure', 'Skip'], 0);
    }

    // unknown shape
    return _Q(d.toString(), ['Yes', 'No', 'Not sure', 'Skip'], 0);
  }

  void shuffleOptions(Random rng) {
    final orig = List<String>.from(options);
    final correctText = options[correctIndex];
    orig.shuffle(rng);
    final newIndex = orig.indexOf(correctText);
    options
      ..clear()
      ..addAll(orig);
    correctIndex = newIndex;
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onBack;
  const _EmptyState({required this.onBack});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.help_outline, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('No questions found for this asteroid.'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.map),
              label: const Text('Back to Asteroids'),
            ),
          ],
        ),
      ),
    );
  }
}

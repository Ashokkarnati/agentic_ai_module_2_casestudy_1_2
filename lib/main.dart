import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// ⚠️ PASTE YOUR GEMINI API KEY HERE
const String apiKey = "AQ.Ab8RN6IHsENPUFU0hjUFI80BpX3VFKmB0gDxiwO1q1d90aU8-g";

void main() {
  runApp(const Module2CaseStudiesApp());
}

class Module2CaseStudiesApp extends StatelessWidget {
  const Module2CaseStudiesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Module 2 Case Studies',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const CS1CustomerSupportScreen(),
    const CS2PromptStrategyScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.indigo,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.support_agent),
            label: 'CS 1: Support Bot',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.compare_arrows),
            label: 'CS 2: Prompt Strategy',
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CASE STUDY 1: CUSTOMER SUPPORT CHATBOT
// (Intent Detection, Fallback & Structured UI)
// ==========================================
class CS1CustomerSupportScreen extends StatefulWidget {
  const CS1CustomerSupportScreen({super.key});

  @override
  State<CS1CustomerSupportScreen> createState() =>
      _CS1CustomerSupportScreenState();
}

class _CS1CustomerSupportScreenState extends State<CS1CustomerSupportScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  Future<void> _processSupportQuery() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();

    setState(() {
      _messages.add({"role": "user", "text": text});
      _isLoading = true;
    });

    // Structured Prompt instructing LLM to output valid JSON with Intent and Fallback
    final prompt = """
You are an e-commerce customer support AI assistant. 
Analyze the customer query and classify it into one of these intent categories: 
[ORDER_STATUS, REFUND_REQUEST, TECH_ISSUE, GENERAL_QUERY, UNKNOWN].

User Query: "$text"

Respond ONLY with a valid JSON object matching this structure:
{
  "intent": "<INTENT_CATEGORY>",
  "is_fallback": <true if UNKNOWN, false otherwise>,
  "reply": "<Friendly customer response>",
  "action_required": "<Suggested next action for user or agent>"
}
""";

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$apiKey',
      );

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": prompt}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String rawText =
        data['candidates'][0]['content']['parts'][0]['text'];

        // Clean JSON Markdown formatting if returned
        final cleanJson = rawText
            .replaceAll("```json", "")
            .replaceAll("```", "")
            .trim();

        final parsed = jsonDecode(cleanJson);

        setState(() {
          _messages.add({
            "role": "model",
            "intent": parsed['intent'] ?? 'UNKNOWN',
            "is_fallback": parsed['is_fallback'] ?? false,
            "reply": parsed['reply'] ?? rawText,
            "action": parsed['action_required'] ?? 'None',
          });
        });
      } else {
        setState(() {
          _messages.add({
            "role": "model",
            "intent": "ERROR",
            "is_fallback": true,
            "reply": "Error from server: ${response.statusCode}",
            "action": "Please try again later."
          });
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({
          "role": "model",
          "intent": "FALLBACK",
          "is_fallback": true,
          "reply": "I'm having trouble connecting to support right now.",
          "action": "Connect to Human Agent"
        });
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CS 1: Support Assistant'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';

                if (isUser) {
                  return Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.indigo,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        msg['text'],
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  );
                }

                // Structured LLM Support Card
                final isFallback = msg['is_fallback'] == true;
                return Card(
                  color: isFallback ? Colors.amber.shade50 : Colors.indigo.shade50,
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Chip(
                              label: Text(
                                "Intent: ${msg['intent']}",
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: isFallback
                                  ? Colors.amber.shade200
                                  : Colors.indigo.shade200,
                            ),
                            if (isFallback)
                              const Text(
                                "⚠️ Fallback Triggered",
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          msg['reply'] ?? '',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const Divider(),
                        Text(
                          "Suggested Action: ${msg['action']}",
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'e.g. "Where is my package?" or "asdfghj"',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  color: Colors.indigo,
                  onPressed: _processSupportQuery,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// CASE STUDY 2: PROMPT STRATEGY COMPARISON
// ==========================================
class CS2PromptStrategyScreen extends StatefulWidget {
  const CS2PromptStrategyScreen({super.key});

  @override
  State<CS2PromptStrategyScreen> createState() =>
      _CS2PromptStrategyScreenState();
}

class _CS2PromptStrategyScreenState extends State<CS2PromptStrategyScreen> {
  final TextEditingController _taskController = TextEditingController(
    text: "Extract key points & urgency from: My laptop screen keeps flickering and turned off completely during an exam!",
  );

  String _zeroShotResult = "Awaiting execution...";
  String _fewShotResult = "Awaiting execution...";
  String _structuredResult = "Awaiting execution...";
  bool _isLoading = false;

  Future<String> _callApi(String prompt) async {
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$apiKey',
    );

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "contents": [
          {
            "parts": [
              {"text": prompt}
            ]
          }
        ]
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['candidates'][0]['content']['parts'][0]['text'];
    } else {
      return "Error: ${response.statusCode}";
    }
  }

  Future<void> _compareStrategies() async {
    setState(() {
      _isLoading = true;
      _zeroShotResult = "Executing Zero-Shot...";
      _fewShotResult = "Executing Few-Shot...";
      _structuredResult = "Executing Structured JSON...";
    });

    final taskText = _taskController.text.trim();

    // 1. Zero-shot
    final zeroShotPrompt = "Summarize and assign urgency level: $taskText";

    // 2. Few-shot
    final fewShotPrompt = """
Summarize and assign urgency based on examples:

Task: "Phone battery draining in 1 hour" -> Summary: Battery issue | Urgency: Medium
Task: "Payment fails but account debited" -> Summary: Payment failure | Urgency: High

Task: "$taskText" ->
""";

    // 3. Structured Output Prompt
    final structuredPrompt = """
Analyze this task and output ONLY valid JSON format with keys 'summary', 'urgency', 'category':
Task: "$taskText"
""";

    try {
      final results = await Future.wait([
        _callApi(zeroShotPrompt),
        _callApi(fewShotPrompt),
        _callApi(structuredPrompt),
      ]);

      setState(() {
        _zeroShotResult = results[0];
        _fewShotResult = results[1];
        _structuredResult = results[2];
      });
    } catch (e) {
      setState(() {
        _zeroShotResult = _fewShotResult = _structuredResult = "Failed: $e";
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CS 2: Strategy Evaluation'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _taskController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Input Task Text',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _compareStrategies,
              icon: const Icon(Icons.bolt),
              label: Text(_isLoading ? "Evaluating..." : "Run Strategy Comparison"),
            ),
            const SizedBox(height: 16),
            _OutputBox(title: "1. Zero-Shot Output", content: _zeroShotResult),
            const SizedBox(height: 10),
            _OutputBox(title: "2. Few-Shot Output", content: _fewShotResult),
            const SizedBox(height: 10),
            _OutputBox(
              title: "3. Structured JSON Output",
              content: _structuredResult,
              highlight: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _OutputBox extends StatelessWidget {
  final String title;
  final String content;
  final bool highlight;

  const _OutputBox({
    required this.title,
    required this.content,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? Colors.indigo.shade50 : Colors.grey[100],
        border: Border.all(
          color: highlight ? Colors.indigo : Colors.grey[300]!,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: highlight ? Colors.indigo : Colors.black87,
            ),
          ),
          const Divider(),
          Text(
            content,
            style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
}
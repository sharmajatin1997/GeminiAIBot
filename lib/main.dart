import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: TravelBotApp(),
  ));
}

class TravelBotApp extends StatefulWidget {
  const TravelBotApp({super.key});

  @override
  State<TravelBotApp> createState() => _TravelBotAppState();
}

class _TravelBotAppState extends State<TravelBotApp> {
  final String apiKey = "AIzaSyDJiL-dd30lwyZWqhGJQEP8mdclnXiQyls";

  final TextEditingController destinationCtrl = TextEditingController();
  final TextEditingController budgetCtrl = TextEditingController();
  final TextEditingController peopleCtrl = TextEditingController();
  final TextEditingController chatCtrl = TextEditingController();

  final ScrollController _scrollController = ScrollController(); // 🔥 NEW

  bool isTripSetup = false;
  bool isLoading = false;
  bool isTyping = false;

  String systemPrompt = "";
  List<Map<String, String>> messages = [];

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void setupTrip() {
    if (destinationCtrl.text.isEmpty) return;

    systemPrompt = """
You are an AI Travel Planner.
Trip Details:
Destination: ${destinationCtrl.text}
Budget: ₹${budgetCtrl.text}
People: ${peopleCtrl.text}

Rules:
- Sirf isi trip ke baare me baat karo
- Budget friendly suggestions do
- Indian context use karo
- SHORT AND CONCISE ANSWERS
- Maximum 2-3 lines mein jawab do ya bullet points use karo
- AGAR user "nai","na", "nahi", "no","noo","nooo", "mat batao", "cancel","rehne do", "chhod do" bole
  TOH koi suggestion mat do
- Aise case me sirf ek line bolo:
  "Theek hai 👍 agar baad me help chahiye to batao"
""";

    setState(() {
      isTripSetup = true;
      messages.add({
        "bot":
        "Trip setup ho gayi hai ✅ ${destinationCtrl.text} ke baare me puchiye"
      });
    });

    _scrollToBottom();
  }

  Future<void> typeWriterEffect(String fullText) async {
    String currentText = "";

    setState(() {
      isTyping = true;
      isLoading = false;
      messages.add({"bot": ""});
    });

    _scrollToBottom();

    int botIndex = messages.length - 1;

    for (int i = 0; i < fullText.length; i++) {
      await Future.delayed(const Duration(milliseconds: 25));
      if (!mounted) return;

      currentText += fullText[i];
      setState(() {
        messages[botIndex]["bot"] = currentText;
      });

      _scrollToBottom(); // 🔥 auto scroll while typing
    }

    if (mounted) {
      setState(() {
        isTyping = false;
      });
    }
  }

  Future<void> sendMessage() async {
    if (isLoading || isTyping) return;

    final text = chatCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add({"user": text});
      chatCtrl.clear();
      isLoading = true;
    });

    _scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse(
          "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey",
        ),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "contents": [
            {
              "role": "user",
              "parts": [
                {"text": "$systemPrompt\n\nUser: $text"}
              ]
            }
          ]
        }),
      );

      final data = jsonDecode(response.body);
      final aiText =
      data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"];

      await typeWriterEffect(aiText ?? "AI ka response empty hai");
    } catch (e) {
      await typeWriterEffect("❌ Error: API call fail ho gayi");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Travel Planner"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: isTripSetup ? chatUI() : setupUI(),
    );
  }

  Widget setupUI() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.travel_explore, size: 80, color: Colors.teal),
          const SizedBox(height: 20),
          TextField(
            controller: destinationCtrl,
            decoration: const InputDecoration(
              labelText: "Destination",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: budgetCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "Budget (₹)",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: peopleCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "People",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: setupTrip,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: const Text(
                "Plan My Trip",
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget chatUI() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scrollController, // 🔥 attach controller
            padding: const EdgeInsets.all(10),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final isUser = messages[index].containsKey("user");
              return Align(
                alignment:
                isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: isUser
                        ? Colors.teal[100]
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    isUser
                        ? messages[index]["user"]!
                        : messages[index]["bot"]!,
                  ),
                ),
              );
            },
          ),
        ),

        if (isLoading)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 6),
            child: Row(
              children: const [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text(
                  "AI is thinking...",
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),

        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: chatCtrl,
                  enabled: !isTyping,
                  decoration: const InputDecoration(
                    hintText: "Travel ya budget puchiye...",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton(
                onPressed:
                (isLoading || isTyping) ? null : sendMessage,
                icon: const Icon(Icons.send, color: Colors.teal),
              )
            ],
          ),
        )
      ],
    );
  }
}

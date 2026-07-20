import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import '../providers/map_provider.dart';
import 'package:geolocator/geolocator.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.isUser, required this.timestamp});
}

class AiService {
  static const String _apiKey = 'Key'; 

  late final GenerativeModel _model;
  late final ChatSession _chat;
  bool _isInitialized = false;

  final String _systemInstruction = """
    Jesteś profesjonalnym, mobilnym asystentem turystycznym. 
    Twoim celem jest pomaganie użytkownikowi w zwiedzaniu.

    WAŻNE: 
    Jeśli użytkownik prosi o znalezienie miejsc (restauracje, zabytki, sklepy),
    NIE PISZ ZWYKŁEGO TEKSTU.
    Zwróć odpowiedź TYLKO w formacie JSON (bez Markdown ```json```), według schematu:
    {
      "isMapData": true,
      "textResponse": "Oto lista miejsc...",
      "locations": [
        {"name": "Nazwa", "desc": "Krótki opis", "lat": 52.2, "lng": 21.0, "type": "attraction"}
      ]
    }
    Dostępne typy: attraction, food, hotel, shop, other.
    
    Jeśli to zwykła rozmowa, zwróć JSON:
    {
      "isMapData": false,
      "textResponse": "Treść twojej odpowiedzi..."
    } 
    ZASADY:
    1. Odpowiadaj konkretnie i na temat.
    2. Jeśli użytkownik pyta o historię, opowiedz ciekawostkę, ale nie pisz książki.
    3. Jeśli użytkownik pyta "gdzie zjeść", zasugeruj kuchnię regionalną.
    4. Formatuj odpowiedzi używając czytelnych akapitów.
    5. Zachowuj się uprzejmie i entuzjastycznie.
  """;
  
  Future<void> _initModel() async {
    if (_isInitialized) return;

    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: _apiKey,
    );

    _chat = _model.startChat(history: [
      Content.text("Instrukcja systemowa: $_systemInstruction"),
      Content.model([TextPart("Zrozumiałem. Jestem gotowy do działania jako przewodnik.")])
    ]);

    _isInitialized = true;
  }
  Future<String> _getLocationContext() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return " (Lokalizacja nieznana - brak uprawnień)";
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        return " (Lokalizacja nieznana - brak uprawnień trwałych)";
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high
      );
      
      return " [Moja aktualna lokalizacja GPS: Lat: ${position.latitude}, Lng: ${position.longitude}]";
    } catch (e) {
      return " (Błąd pobierania lokalizacji)";
    }
  }

  Future<String> getResponse(String query) async {
    try {
      await _initModel();

      String locationInfo = await _getLocationContext();
      
      String finalPrompt = "$query $locationInfo";

      final content = Content.text(finalPrompt);
      final response = await _chat.sendMessage(content);

      return response.text ?? "Brak odpowiedzi.";
    } catch (e) {
      return "Błąd: $e";
    }
  }
}

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AiService _aiService = AiService();

  final List<ChatMessage> _messages = [
    ChatMessage(
      text: "Cześć! Jestem Twoim przewodnikiem AI. W czym mogę pomóc?", 
      isUser: false, 
      timestamp: DateTime.now()
    ),
  ];

  bool _isTyping = false;

  final List<String> _suggestedPrompts = [
    "Co widzę przed sobą?",
    "Opowiedz historię tego miejsca",
    "Gdzie zjeść coś regionalnego?",
    "Plan zwiedzania na 2 godziny"
  ];

  void _handleSubmitted(String text) async {
    if (text.trim().isEmpty) return;
    
    _textController.clear();

    setState(() {
      _messages.add(ChatMessage(
        text: text, 
        isUser: true, 
        timestamp: DateTime.now()
      ));
      _isTyping = true;
    });
    _scrollToBottom();

    String rawResponse = await _aiService.getResponse(text);

    if (!mounted) return;

    try {
      String cleanJson = rawResponse
          .replaceAll(RegExp(r'^```json'), '')
          .replaceAll(RegExp(r'^```'), '')
          .replaceAll(RegExp(r'```$'), '')
          .trim();

      Map<String, dynamic> data = jsonDecode(cleanJson);

      String aiText = data['textResponse'] ?? "Oto znalezione miejsca.";

      setState(() {
        _messages.add(ChatMessage(
          text: aiText, 
          isUser: false, 
          timestamp: DateTime.now()
        ));
        _isTyping = false;
      });

      if (data['isMapData'] == true && data['locations'] != null) {
        List<dynamic> rawLocations = data['locations'];
        List<MapLocation> parsedLocations = [];

        for (var item in rawLocations) {
          PlaceType type = PlaceType.values.firstWhere(
            (e) => e.toString().split('.').last == item['type'],
            orElse: () => PlaceType.other,
          );

          parsedLocations.add(MapLocation(
            name: item['name'] ?? "Nieznane miejsce",
            description: item['desc'] ?? "",
            position: LatLng(
              (item['lat'] as num).toDouble(),
              (item['lng'] as num).toDouble()
            ),
            type: type,
          ));
        }

        Provider.of<MapProvider>(context, listen: false)
            .updateLocationsFromAI(parsedLocations);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.map, color: Colors.white),
                const SizedBox(width: 10),
                Text("Dodano ${parsedLocations.length} pkt na mapie!"),
              ],
            ),
            backgroundColor: Colors.teal,
            action: SnackBarAction(
              label: "POKAŻ",
              textColor: Colors.white,
              onPressed: () {
              },
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }

    } catch (e) {
     print("Błąd parsowania JSON lub zwykła wiadomość: $e");
      
      setState(() {
        _messages.add(ChatMessage(
          text: rawResponse,
          isUser: false, 
          timestamp: DateTime.now()
        ));
        _isTyping = false;
      });
    }

    _scrollToBottom();
  }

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

  void _onSuggestionClicked(String suggestion) {
    _textController.text = "$suggestion "; 
    _textController.selection = TextSelection.fromPosition(TextPosition(offset: _textController.text.length));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.teal),
            SizedBox(width: 10),
            Text("AI Przewodnik"),
          ],
        ),
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return ChatBubble(message: _messages[index]);
              },
            ),
          ),

          if (_isTyping)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Gemini pisze...", style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
              ),
            ),

          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: _suggestedPrompts.map((prompt) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(prompt),
                          backgroundColor: Colors.teal.shade50,
                          labelStyle: TextStyle(color: Colors.teal.shade800),
                          onPressed: () => _onSuggestionClicked(prompt),
                          avatar: const Icon(Icons.lightbulb_outline, size: 16, color: Colors.teal),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          decoration: InputDecoration(
                            hintText: "Zapytaj o miejsce...",
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          ),
                          onSubmitted: _handleSubmitted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FloatingActionButton(
                        mini: true,
                        onPressed: () => _handleSubmitted(_textController.text),
                        backgroundColor: Colors.teal,
                        child: const Icon(Icons.send, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isMe = message.isUser;
    
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isMe ? Colors.teal : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(0),
            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
          ),
          boxShadow: [
            if (!isMe) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))
          ]
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: isMe ? Colors.white : Colors.black87,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
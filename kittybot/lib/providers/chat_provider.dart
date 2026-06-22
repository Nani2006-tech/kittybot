import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/message.dart';

class ChatProvider with ChangeNotifier {
  List<Message> _messages = [];
  bool _isLoading = false;
  bool _isFriendMode = false;
  String _selectedModel = 'gemini-2.0-flash'; // Default model
  String? _currentSessionId;
  final SupabaseClient _supabase = Supabase.instance.client;

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isFriendMode => _isFriendMode;
  String get selectedModel => _selectedModel;

  ChatProvider() {
    _initializeSession();
  }

  void _initializeSession() {
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _messages = [];
    saveSession();
  }

  void toggleFriendMode() {
    _isFriendMode = !_isFriendMode;
    saveSession();
    notifyListeners();
  }

  void setModel(String model) {
    _selectedModel = model;
    saveSession();
    notifyListeners();
  }

  Future<void> startNewSession() async {
    await saveSession();
    _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    _messages.clear();
    saveSession();
    notifyListeners();
  }

  Future<String?> uploadImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile == null) {
        throw Exception('No image selected');
      }

      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${pickedFile.name}';
      final fileBytes = await pickedFile.readAsBytes();

      await _supabase.storage.from('images').uploadBinary(
            fileName,
            fileBytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      final publicUrl = _supabase.storage.from('images').getPublicUrl(fileName);

      if (publicUrl.isEmpty) {
        throw Exception('Failed to retrieve public URL');
      }

      return publicUrl;
    } catch (e) {
      print('Image upload error: $e');
      throw Exception('Image upload failed: $e');
    }
  }

  Future<void> sendMessage(String content) async {
    _isLoading = true;
    notifyListeners();

    final userMessage = Message(
      role: MessageRole.user,
      content: content,
      timestamp: DateTime.now(),
    );
    _messages.add(userMessage);
    await saveSession();
    notifyListeners();

    try {
      final response = await _callGeminiApi(content);
      final botMessage = Message(
        role: MessageRole.assistant,
        content: response,
        timestamp: DateTime.now(),
      );
      _messages.add(botMessage);
      await saveSession();
    } catch (e) {
      final errorMessage = Message(
        role: MessageRole.error,
        content: 'Error: $e',
        timestamp: DateTime.now(),
      );
      _messages.add(errorMessage);
      await saveSession();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String> summarizeMessages({bool includeAllSessions = false}) async {
    try {
      List<Message> messagesToSummarize = [];

      if (includeAllSessions) {
        final sessions = await getChatHistory();
        for (var session in sessions) {
          final sessionMessages = session['messages'] as List<Message>;
          messagesToSummarize.addAll(sessionMessages);
        }
      } else {
        messagesToSummarize = _messages;
      }

      if (messagesToSummarize.isEmpty) {
        return 'No messages to summarize.';
      }

      final messageContent = messagesToSummarize
          .map(
              (msg) => "${msg.role.toString().split('.').last}: ${msg.content}")
          .join('\n');
      final prompt = "Summarize the following conversation:\n$messageContent";

      return await _callGeminiApi(prompt);
    } catch (e) {
      print('Summarization error: $e');
      throw Exception('Failed to summarize messages: $e');
    }
  }

  Future<String> _callGeminiApi(String prompt) async {
    const apiKey =
        'AIzaSyDhr7xq-2442Xs1N_w1QdKlQC98-kCDcco'; // Replace with your Gemini API key
    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/$_selectedModel:generateContent?key=$apiKey';

    final headers = {
      'Content-Type': 'application/json',
    };

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'text': _isFriendMode
                  ? "Respond in a friendly manner: $prompt"
                  : prompt
            }
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.7,
        'topK': 40,
        'topP': 0.95,
        'maxOutputTokens': 1024,
      },
    });

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        throw Exception('Failed to get response: ${response.body}');
      }
    } catch (e) {
      print('Gemini API error: $e');
      throw Exception('Failed to call Gemini API: $e');
    }
  }

  Future<void> saveSession() async {
    if (_currentSessionId == null) return;

    final sessionData = {
      'session_id': _currentSessionId,
      'created_at': DateTime.now().toIso8601String(),
      'messages': _messages.map((msg) => msg.toJson()).toList(),
      'model': _selectedModel,
      'friend_mode': _isFriendMode,
    };

    try {
      await _supabase.from('chat_sessions').upsert(sessionData);
      print('Session saved successfully: $_currentSessionId');
    } catch (e) {
      print('Error saving session: $e');
      if (e.toString().contains('404')) {
        print('Table "chat_sessions" not found. Please create it in Supabase.');
      }
      throw Exception('Failed to save session: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getChatHistory() async {
    try {
      final response = await _supabase
          .from('chat_sessions')
          .select()
          .order('created_at', ascending: false);

      print('Fetched chat history: ${response.length} sessions');
      return response.map((session) {
        final messagesJson = session['messages'] as List<dynamic>;
        final messages =
            messagesJson.map((msgJson) => Message.fromJson(msgJson)).toList();
        return {
          'session_id': session['session_id'],
          'created_at': session['created_at'],
          'messages': messages,
          'model': session['model'],
          'friend_mode': session['friend_mode'],
        };
      }).toList();
    } catch (e) {
      print('Error fetching chat history: $e');
      if (e.toString().contains('404')) {
        print('Table "chat_sessions" not found. Please create it in Supabase.');
      }
      throw Exception('Failed to fetch chat history: $e');
    }
  }

  Future<void> deleteSession(String sessionId) async {
    try {
      await _supabase
          .from('chat_sessions')
          .delete()
          .eq('session_id', sessionId);
      print('Session deleted successfully: $sessionId');
      if (_currentSessionId == sessionId) {
        _currentSessionId = null;
        _messages.clear();
        _initializeSession();
      }
    } catch (e) {
      print('Error deleting session: $e');
      if (e.toString().contains('404')) {
        print('Table "chat_sessions" not found. Please create it in Supabase.');
      }
      throw Exception('Failed to delete session: $e');
    }
  }
}

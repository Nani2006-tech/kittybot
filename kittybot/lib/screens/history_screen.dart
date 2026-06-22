import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';

final supabase = SupabaseClient(
  'https://vduoxfcddksibwrpiuqd.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZkdW94ZmNkZGtzaWJ3cnBpdXFkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3MzkxOTY4MjAsImV4cCI6MjA1NDc3MjgyMH0.GPLhjbM1JJ1_Hk6AqyRnvirFaW3bpkG91YMZ0qhGhpQ',
);

class ChatHistoryPage extends StatefulWidget {
  const ChatHistoryPage({super.key});

  @override
  State<ChatHistoryPage> createState() => _ChatHistoryPageState();
}

class _ChatHistoryPageState extends State<ChatHistoryPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _chatHistory = [];

  @override
  void initState() {
    super.initState();
    _fetchChatHistory();
  }

  Future<void> _fetchChatHistory() async {
    try {
      final response = await supabase
          .from('chat_sessions')
          .select('*')
          .order('created_at', ascending: false);

      _chatHistory = (response as List).map((session) {
        return {
          'session_id': session['session_id'],
          'created_at': session['created_at'],
          'model': session['model'],
          'friend_mode': session['friend_mode'],
          'messages': (session['messages'] as List).map((msg) {
            return {
              'role': msg['role'],
              'content': msg['content'],
              'timestamp': msg['timestamp'],
            };
          }).toList(),
        };
      }).toList();

      // Filter out sessions with no messages
      _chatHistory = _chatHistory
          .where((session) => (session['messages'] as List).isNotEmpty)
          .toList();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching chat history: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteSession(String sessionId) async {
    try {
      await supabase.from('chat_sessions').delete().eq('session_id', sessionId);
      _fetchChatHistory();
    } catch (e) {
      print('Error deleting session: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh).animate().rotate(duration: 500.ms),
            onPressed: _fetchChatHistory,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: const CircularProgressIndicator()
                  .animate()
                  .scale(duration: 600.ms, curve: Curves.easeInOut))
          : _chatHistory.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.chat_bubble_outline,
                              size: 64, color: Colors.grey)
                          .animate()
                          .fadeIn(duration: 600.ms),
                      const SizedBox(height: 16),
                      const Text(
                        'No chat history found',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ).animate().slideY(duration: 600.ms, begin: 0.2, end: 0),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchChatHistory,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _chatHistory.length,
                    itemBuilder: (context, index) {
                      final session = _chatHistory[index];
                      final sessionId = session['session_id'];
                      final createdAt = session['created_at'];
                      final messages = session['messages'] as List;
                      final model = session['model'];
                      final friendMode = session['friend_mode'];

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 8),
                        child: ExpansionTile(
                          leading: Icon(
                            friendMode ? Icons.person : Icons.smart_toy,
                            color: Theme.of(context).primaryColor,
                          ),
                          title: Text(
                            'Session: ${sessionId.substring(0, 8)}...',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Model: $model'),
                              Text('Friend Mode: ${friendMode ? "ON" : "OFF"}'),
                              Text('Created: $createdAt'),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red)
                                .animate()
                                .scale(duration: 300.ms),
                            onPressed: () => _confirmDelete(context, sessionId),
                          ),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              constraints: const BoxConstraints(maxHeight: 300),
                              child: ListView.builder(
                                itemCount: messages.length,
                                itemBuilder: (context, msgIndex) {
                                  final msg = messages[msgIndex];
                                  final isUser = msg['role'] == 'user';
                                  return GestureDetector(
                                    onTap: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: Text('${msg['role']} Message'),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                  'Content: ${msg['content']}'),
                                              const SizedBox(height: 8),
                                              Text('Time: ${msg['timestamp']}'),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Close'),
                                            ),
                                          ],
                                        ).animate().scale(duration: 300.ms),
                                      );
                                    },
                                    onLongPress: () {
                                      Clipboard.setData(
                                          ClipboardData(text: msg['content']));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Message copied to clipboard')),
                                      );
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                          vertical: 4, horizontal: 8),
                                      child: Row(
                                        mainAxisAlignment: isUser
                                            ? MainAxisAlignment.end
                                            : MainAxisAlignment.start,
                                        children: [
                                          Flexible(
                                            child: Container(
                                              constraints: BoxConstraints(
                                                  maxWidth:
                                                      MediaQuery.of(context)
                                                              .size
                                                              .width *
                                                          0.7),
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: isUser
                                                    ? Theme.of(context)
                                                        .primaryColor
                                                        .withOpacity(0.1)
                                                    : Colors.grey
                                                        .withOpacity(0.1),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                msg['content'],
                                                style: const TextStyle(
                                                    fontSize: 16),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ).animate().slideX(
                                        duration: 400.ms,
                                        delay: (msgIndex * 100).ms,
                                        begin: isUser ? 0.2 : -0.2,
                                        end: 0,
                                      );
                                },
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(
                            duration: 600.ms,
                            delay: (index * 100).ms,
                          );
                    },
                  ),
                ),
    );
  }

  void _confirmDelete(BuildContext context, String sessionId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            const Expanded(
                child: Text('Are you sure you want to delete this session?')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await _deleteSession(sessionId);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
    );
  }
}

enum MessageRole { user, assistant, error }

class Message {
  final MessageRole role;
  final String content;
  final DateTime timestamp;

  Message({
    required this.role,
    required this.content,
    required this.timestamp,
  });

  // Convert Message to JSON
  Map<String, dynamic> toJson() {
    return {
      'role': role.toString().split('.').last, // Store enum as string
      'content': content,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  // Create Message from JSON
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      role: MessageRole.values.firstWhere(
        (e) => e.toString() == 'MessageRole.${json['role']}',
        orElse: () => MessageRole.error,
      ),
      content: json['content'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
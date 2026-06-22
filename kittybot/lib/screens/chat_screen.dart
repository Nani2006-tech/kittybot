import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:animate_do/animate_do.dart';
import '../models/message.dart';
import '../providers/chat_provider.dart';
import '../providers/theme_provider.dart';
import 'history_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  ChatScreenState createState() => ChatScreenState();
}

class ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  bool _isMenuOpen = false;
  late AnimationController _menuAnimationController;
  late Animation<double> _rotateAnimation;
  late Animation<double> _borderRadiusAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _translateAnimation;

  @override
  void initState() {
    super.initState();
    _menuAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _rotateAnimation = Tween<double>(begin: 0, end: 0.4).animate(
      CurvedAnimation(
          parent: _menuAnimationController, curve: Curves.easeInOutQuad),
    );
    _borderRadiusAnimation = Tween<double>(begin: 0, end: 40).animate(
      CurvedAnimation(
          parent: _menuAnimationController, curve: Curves.easeInOut),
    );
    _scaleAnimation = Tween<double>(begin: 1, end: 0.75).animate(
      CurvedAnimation(
          parent: _menuAnimationController, curve: Curves.easeInOut),
    );
    _translateAnimation = Tween<double>(begin: 0, end: 220).animate(
      CurvedAnimation(
          parent: _menuAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _menuAnimationController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (_isMenuOpen) {
      _menuAnimationController.reverse().then((_) {
        setState(() => _isMenuOpen = false);
      });
    } else {
      setState(() => _isMenuOpen = true);
      _menuAnimationController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor =
        themeProvider.isDarkTheme ? Colors.white : const Color(0xFF09090B);
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 200,
          child: Container(
            color: themeProvider.isDarkTheme
                ? const Color(0xFF2D2D30)
                : Colors.grey[200],
            padding: const EdgeInsets.only(top: kToolbarHeight),
            child: Material(
              color: Colors.transparent,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.history, color: textColor),
                    title: Text('History', style: TextStyle(color: textColor)),
                    onTap: () {
                      _toggleMenu();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const ChatHistoryPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _menuAnimationController,
          builder: (context, child) {
            return Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateY(_rotateAnimation.value)
                ..translate(_translateAnimation.value)
                ..scale(_scaleAnimation.value),
              child: ClipRRect(
                borderRadius:
                    BorderRadius.circular(_borderRadiusAnimation.value),
                child: Scaffold(
                  appBar: AppBar(
                    leading: IconButton(
                      icon: Icon(
                        Icons.menu,
                        color: themeProvider.isDarkTheme
                            ? Colors.white
                            : const Color(0xFF09090B),
                      ),
                      onPressed: _toggleMenu,
                      tooltip: 'Menu',
                    ),
                    title: const ModelSelectionDropdown(),
                    centerTitle: true,
                    backgroundColor: themeProvider.isDarkTheme
                        ? const Color(0xFF09090B)
                        : Colors.white,
                    elevation: 0,
                    actions: [
                      IconButton(
                        icon: Icon(
                          Icons.brightness_6,
                          color: themeProvider.isDarkTheme
                              ? Colors.white
                              : const Color(0xFF09090B),
                        ),
                        onPressed: () {
                          themeProvider.toggleTheme();
                        },
                        tooltip: 'Toggle Theme',
                      ),
                    ],
                  ),
                  resizeToAvoidBottomInset: true,
                  backgroundColor: themeProvider.isDarkTheme
                      ? const Color(0xFF09090B)
                      : Colors.white,
                  body: Stack(
                    children: const [
                      ChatMessages(),
                      Positioned(
                        bottom: 32,
                        left: 0,
                        right: 0,
                        child: Center(child: ChatInput()),
                      ),
                      FloatingActionButtons(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class ModelSelectionDropdown extends StatefulWidget {
  const ModelSelectionDropdown({super.key});

  @override
  _ModelSelectionDropdownState createState() => _ModelSelectionDropdownState();
}

class _ModelSelectionDropdownState extends State<ModelSelectionDropdown>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  bool _isHovered = false;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.0, end: 0.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 10.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pulseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _handleModelChange(String? value, ChatProvider chatProvider) {
    if (value != null) {
      if (value == chatProvider.selectedModel) {
        setState(() => _showError = true);
        _shakeController.forward().then((_) {
          _shakeController.reset();
          setState(() => _showError = false);
        });
      } else {
        chatProvider.setModel(value);
        _pulseController.forward(from: 0);
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final accentColor = themeProvider.isDarkTheme
        ? const Color(0xFF2563EB)
        : const Color(0xFF4B5EAA);
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => _animationController.forward(),
        onTapUp: (_) => _animationController.reverse(),
        onTapCancel: () => _animationController.reverse(),
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: AnimatedBuilder(
            animation: _shakeAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(_showError ? _shakeAnimation.value : 0, 0),
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      if (_isHovered)
                        BoxShadow(
                          color: accentColor.withOpacity(0.3),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                    ],
                  ),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(chatProvider.selectedModel),
                    value: chatProvider.selectedModel,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: themeProvider.isDarkTheme
                          ? const Color(0xFF2D2D30)
                          : Colors.grey[200],
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                    isExpanded: true,
                    hint: Text(
                      'Select a model',
                      style: TextStyle(
                        color: themeProvider.isDarkTheme
                            ? Colors.white
                            : const Color(0xFF09090B),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'gemini-2.0-flash-thinking-exp-01-21',
                        child: Row(
                          children: [
                            Icon(Icons.memory, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 2.0 Flash Thinking'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-2.5-flash-preview-04-17',
                        child: Row(
                          children: [
                            Icon(Icons.speed, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 2.5 Flash'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-2.5-pro-preview-03-25',
                        child: Row(
                          children: [
                            Icon(Icons.memory, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 2.5 Pro'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-2.0-flash',
                        child: Row(
                          children: [
                            Icon(Icons.speed, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 2.0 Flash'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-2.0-pro-exp-02-05',
                        child: Row(
                          children: [
                            Icon(Icons.memory, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 2.0 Pro'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-exp-1206',
                        child: Row(
                          children: [
                            Icon(Icons.memory, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-1.5-pro-exp-0827',
                        child: Row(
                          children: [
                            Icon(Icons.memory, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 1.5 Pro'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'gemini-1.5-flash-8b',
                        child: Row(
                          children: [
                            Icon(Icons.speed, size: 20),
                            SizedBox(width: 8),
                            Text('Gemini 1.5 Flash-8B'),
                          ],
                        ),
                      ),
                    ],
                    onChanged: (value) =>
                        _handleModelChange(value, chatProvider),
                    icon: Icon(Icons.arrow_drop_down, color: accentColor),
                    dropdownColor: themeProvider.isDarkTheme
                        ? const Color(0xFF2D2D30)
                        : Colors.grey[200],
                    style: TextStyle(
                      color: themeProvider.isDarkTheme
                          ? Colors.white
                          : const Color(0xFF09090B),
                      fontSize: 16,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class ChatMessages extends StatefulWidget {
  const ChatMessages({super.key});

  @override
  _ChatMessagesState createState() => _ChatMessagesState();
}

class _ChatMessagesState extends State<ChatMessages> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      chatProvider.addListener(_onMessagesChanged);
      _scrollToBottom();
    });
  }

  void _onMessagesChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _scrollToBottom();
      });
    }
  }

  @override
  void dispose() {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    chatProvider.removeListener(_onMessagesChanged);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16).copyWith(bottom: 100),
      itemCount:
          chatProvider.messages.length + (chatProvider.isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == chatProvider.messages.length && chatProvider.isLoading) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Typing... ⏳',
                style: TextStyle(
                  fontFamily: 'NotoColorEmoji',
                  color: themeProvider.isDarkTheme
                      ? Colors.grey[400]
                      : Colors.grey[600],
                ),
              ),
            ),
          );
        }
        final message = chatProvider.messages[index];
        final isUser = message.role == MessageRole.user;
        final isError = message.role == MessageRole.error;
        return FadeIn(
          duration: const Duration(milliseconds: 300),
          child: MessageBubble(
            message: message,
            isUser: isUser,
            isError: isError,
          ),
        );
      },
    );
  }
}

class MessageBubble extends StatefulWidget {
  final Message message;
  final bool isUser;
  final bool isError;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isUser,
    required this.isError,
  });

  @override
  _MessageBubbleState createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor =
        themeProvider.isDarkTheme ? Colors.white : const Color(0xFF09090B);
    final errorBackground = themeProvider.isDarkTheme
        ? const Color(0xFF7F1D1D)
        : const Color(0xFFFEE2E2);
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Align(
          alignment:
              widget.isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: widget.isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                padding: const EdgeInsets.all(16),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                ),
                decoration: BoxDecoration(
                  color: widget.isError
                      ? errorBackground
                      : widget.isUser
                          ? (themeProvider.isDarkTheme
                              ? const Color(0xFF2D2D30)
                              : Colors.grey[300]!)
                          : (themeProvider.isDarkTheme
                              ? const Color(0xFF3F3F46)
                              : Colors.white),
                  borderRadius: BorderRadius.circular(12).copyWith(
                    topRight:
                        widget.isUser ? Radius.zero : const Radius.circular(12),
                    topLeft:
                        widget.isUser ? const Radius.circular(12) : Radius.zero,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: themeProvider.isDarkTheme
                          ? Colors.black.withOpacity(0.2)
                          : const Color(0x1A0C0D19),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.message.role.toString().split('.').last} (${widget.message.timestamp.toString().substring(11, 16)})',
                      style: TextStyle(
                        fontFamily: 'NotoColorEmoji',
                        color: themeProvider.isDarkTheme
                            ? Colors.grey[400]
                            : Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    MarkdownBody(
                      selectable: true,
                      data: widget.message.content,
                      styleSheet: MarkdownStyleSheet(
                        p: TextStyle(
                          fontFamily: 'NotoColorEmoji',
                          color: widget.isError
                              ? (themeProvider.isDarkTheme
                                  ? Colors.white
                                  : const Color(0xFFDC2626))
                              : (themeProvider.isDarkTheme
                                  ? Colors.white
                                  : const Color(0xFF09090B)),
                          fontSize: 16,
                          fontFamilyFallback: ['NotoColorEmoji'],
                        ),
                        code: TextStyle(
                          fontFamily: 'NotoColorEmoji',
                          backgroundColor: themeProvider.isDarkTheme
                              ? const Color(0xFF18181B)
                              : Colors.grey[100]!,
                          color: themeProvider.isDarkTheme
                              ? Colors.white
                              : const Color(0xFF09090B),
                          fontFamilyFallback: ['NotoColorEmoji'],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatInput extends StatefulWidget {
  const ChatInput({super.key});

  @override
  _ChatInputState createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> with TickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  late AnimationController _animationController;
  late Animation<double> _logoAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  bool _isKeyboardRequested = false;
  bool _showError = false;
  bool _isUploading = false;
  String? _uploadedImageUrl;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _logoAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.bounceOut),
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.3, end: 0.5).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 10.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && !_isKeyboardRequested) {
        _isKeyboardRequested = true;
        _animationController.forward();
        Future.delayed(const Duration(milliseconds: 300), () {
          _isKeyboardRequested = false;
        });
      } else if (!_focusNode.hasFocus) {
        _animationController.reverse();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    _pulseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _uploadImage() async {
    setState(() => _isUploading = true);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    try {
      final imageUrl = await chatProvider.uploadImage();
      if (imageUrl != null) {
        setState(() {
          _uploadedImageUrl = imageUrl;
          _controller.text = 'Analyze this image: $imageUrl';
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload image: $e')),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void _sendMessage(String value, ChatProvider chatProvider) {
    if (value.trim().isNotEmpty && !chatProvider.isLoading) {
      chatProvider.sendMessage(value.trim());
      _controller.clear();
      setState(() {
        _showError = false;
        _uploadedImageUrl = null;
      });
      _focusNode.requestFocus();
    } else {
      setState(() => _showError = true);
      _shakeController.forward().then((_) => _shakeController.reset());
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final textColor =
        themeProvider.isDarkTheme ? Colors.white : const Color(0xFF09090B);
    final accentColor = themeProvider.isDarkTheme
        ? const Color(0xFF2563EB)
        : const Color(0xFF4B5EAA);
    return FocusScope(
      node: FocusScopeNode(canRequestFocus: true),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: themeProvider.isDarkTheme
              ? const Color(0xFF2D2D30)
              : Colors.grey[200]!,
          borderRadius: BorderRadius.circular(100),
          boxShadow: [
            BoxShadow(
              color: themeProvider.isDarkTheme
                  ? Colors.black.withOpacity(0.2)
                  : const Color(0x1A0C0D19),
              blurRadius: 24,
              offset: const Offset(0, 6),
            ),
            if (_focusNode.hasFocus)
              BoxShadow(
                color: accentColor.withOpacity(_pulseAnimation.value),
                blurRadius: 12,
                spreadRadius: 2,
              ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _shakeAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(_showError ? _shakeAnimation.value : 0, 0),
              child: child,
            );
          },
          child: Column(
            children: [
              if (_uploadedImageUrl != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Image uploaded: $_uploadedImageUrl',
                          style: TextStyle(color: textColor, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: textColor, size: 16),
                        onPressed: () {
                          setState(() {
                            _uploadedImageUrl = null;
                            _controller.clear();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Tooltip(
                    message: 'Tap to clear or insert joke',
                    child: MouseRegion(
                      onEnter: (_) => _animationController.forward(),
                      onExit: (_) => _animationController.reverse(),
                      child: GestureDetector(
                        onTap: () {
                          if (_controller.text.isNotEmpty) {
                            _controller.clear();
                            setState(() => _uploadedImageUrl = null);
                          } else {
                            _controller.text = 'Tell me a joke';
                          }
                          _focusNode.requestFocus();
                        },
                        child: ScaleTransition(
                          scale: _logoAnimation,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: accentColor.withOpacity(0.3),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/logo.png',
                                width: 20,
                                height: 20,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: _isUploading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(accentColor),
                            ),
                          )
                        : Icon(Icons.image, color: accentColor),
                    onPressed: _isUploading ? null : _uploadImage,
                    tooltip: 'Upload Image',
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      decoration: InputDecoration(
                        hintText: 'Type your message... 📝',
                        hintStyle: TextStyle(
                          fontFamily: 'NotoColorEmoji',
                          fontSize: 14,
                          color: themeProvider.isDarkTheme
                              ? Colors.grey[400]
                              : Colors.grey[600],
                        ),
                        border: InputBorder.none,
                        suffix: chatProvider.isLoading
                            ? Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ElasticIn(
                                  duration: const Duration(milliseconds: 1000),
                                  child: Text(
                                    '...',
                                    style: TextStyle(
                                      fontFamily: 'NotoColorEmoji',
                                      color: textColor,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.send,
                      onChanged: (value) {
                        if (value.contains('\n')) {
                          _controller.text = value.replaceAll('\n', '');
                          _controller.selection = TextSelection.fromPosition(
                            TextPosition(offset: _controller.text.length),
                          );
                          _sendMessage(_controller.text, chatProvider);
                        }
                      },
                      onSubmitted: (value) {
                        _sendMessage(value, chatProvider);
                      },
                      enabled: !chatProvider.isLoading,
                      style: TextStyle(
                        fontFamily: 'NotoColorEmoji',
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ScaleTransitionButton(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          _sendMessage(_controller.text, chatProvider);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: chatProvider.isLoading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        accentColor),
                                  ),
                                )
                              : Icon(Icons.send, color: accentColor),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ScaleTransitionButton extends StatefulWidget {
  final Widget child;

  const ScaleTransitionButton({super.key, required this.child});

  @override
  _ScaleTransitionButtonState createState() => _ScaleTransitionButtonState();
}

class _ScaleTransitionButtonState extends State<ScaleTransitionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

class FloatingActionButtons extends StatefulWidget {
  const FloatingActionButtons({super.key});

  @override
  _FloatingActionButtonsState createState() => _FloatingActionButtonsState();
}

class _FloatingActionButtonsState extends State<FloatingActionButtons>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleExpand() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  Future<void> _summarizeMessages(ChatProvider chatProvider,
      {bool includeAllSessions = false}) async {
    try {
      final summary = await chatProvider.summarizeMessages(
          includeAllSessions: includeAllSessions);
      final summaryMessage = Message(
        role: MessageRole.assistant,
        content: summary,
        timestamp: DateTime.now(),
      );
      chatProvider.messages.add(summaryMessage);
      await chatProvider.saveSession(); // Updated to use the public method
      chatProvider.notifyListeners();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to summarize messages: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final chatProvider = Provider.of<ChatProvider>(context);
    final iconColor =
        themeProvider.isDarkTheme ? Colors.white : const Color(0xFF09090B);
    return Positioned(
      right: 16,
      bottom: 120,
      child: MouseRegion(
        onEnter: (_) => setState(() {}),
        onExit: (_) => setState(() {}),
        child: Bounce(
          duration: const Duration(milliseconds: 300),
          animate: _isExpanded,
          child: GestureDetector(
            onTap: _toggleExpand,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: themeProvider.isDarkTheme
                    ? const Color(0xFF18181B)
                    : Colors.white,
                borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(999)),
                boxShadow: [
                  BoxShadow(
                    color: themeProvider.isDarkTheme
                        ? Colors.black.withOpacity(0.2)
                        : const Color(0x1A0C0D19),
                    blurRadius: 24,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizeTransition(
                    sizeFactor: _animation,
                    axis: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFabButton(
                          context,
                          icon: chatProvider.isFriendMode
                              ? Icons.person_off
                              : Icons.person,
                          label: chatProvider.isFriendMode
                              ? 'Disable Friend Mode'
                              : 'Enable Friend Mode',
                          onPressed: () {
                            chatProvider.toggleFriendMode();
                          },
                        ),
                        _buildFabButton(
                          context,
                          icon: Icons.add,
                          label: 'New Session',
                          onPressed: () {
                            chatProvider.startNewSession();
                          },
                        ),
                        _buildFabButton(
                          context,
                          icon: Icons.summarize,
                          label: 'Summarize Current Session',
                          onPressed: () {
                            _summarizeMessages(chatProvider,
                                includeAllSessions: false);
                          },
                        ),
                        _buildFabButton(
                          context,
                          icon: Icons.history_edu,
                          label: 'Summarize All Sessions',
                          onPressed: () {
                            _summarizeMessages(chatProvider,
                                includeAllSessions: true);
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                  ),
                  _buildFabButton(
                    context,
                    icon: _isExpanded ? Icons.close : Icons.more_horiz,
                    label: _isExpanded ? 'Close' : 'More',
                    onPressed: _toggleExpand,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFabButton(BuildContext context,
      {required IconData icon,
      required String label,
      required VoidCallback onPressed}) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final iconColor =
        themeProvider.isDarkTheme ? Colors.white : const Color(0xFF09090B);
    return MouseRegion(
      onEnter: (_) => setState(() {}),
      onExit: (_) => setState(() {}),
      child: Tooltip(
        message: label,
        triggerMode: TooltipTriggerMode.longPress,
        child: ScaleTransitionButton(
          child: IconButton(
            icon: Icon(icon, color: iconColor, size: 20),
            onPressed: onPressed,
            hoverColor: iconColor.withOpacity(0.3),
            splashRadius: 20,
          ),
        ),
      ),
    );
  }
}

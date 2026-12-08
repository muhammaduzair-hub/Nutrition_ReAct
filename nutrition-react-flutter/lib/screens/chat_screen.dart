import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  // type: 'user' | 'assistant' | 'error'. An error also carries the 'retry' text.
  final List<Map<String, String>> _messages = [
    {
      'type': 'assistant',
      'text': 'Hello! I\'m your nutrition AI assistant. Ask me anything about your fitness goals and I\'ll help you optimize your nutrition plan.'
    },
  ];
  bool _thinking = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty || _thinking) return;
    _controller.clear();
    setState(() {
      // A new question replaces any old failure, so Retry never points at a stale one.
      _messages.removeWhere((m) => m['type'] == 'error');
      _messages.add({'type': 'user', 'text': text});
    });
    _ask(text);
  }

  void _retry(Map<String, String> errorMessage) {
    if (_thinking) return;
    setState(() => _messages.remove(errorMessage));
    _ask(errorMessage['retry']!);
  }

  Future<void> _ask(String text) async {
    setState(() => _thinking = true);
    _scrollToEnd();
    Map<String, String> result;
    try {
      result = {'type': 'assistant', 'text': await ApiService().sendChat(text)};
    } catch (error) {
      if (error is ApiException && error.statusCode == 401) {
        // Session is gone: the app root swaps back to the login screen.
        WidgetsBinding.instance.addPostFrameCallback((_) => ApiService().logout());
        if (mounted) setState(() => _thinking = false);
        return;
      }
      result = {
        'type': 'error',
        'text': error is ApiException
            ? error.message
            : 'Could not reach the server. Check your connection and retry.',
        'retry': text,
      };
    }
    if (!mounted) return;
    setState(() {
      _thinking = false;
      _messages.add(result);
    });
    _scrollToEnd();
  }

  Widget _bubble(BuildContext context, Map<String, String> message) {
    final scheme = Theme.of(context).colorScheme;
    final type = message['type'];
    final isUser = type == 'user';
    final isError = type == 'error';
    final background = isUser
        ? scheme.primary
        : isError
            ? scheme.errorContainer
            : scheme.primaryContainer;
    final foreground = isUser
        ? scheme.onPrimary
        : isError
            ? scheme.onErrorContainer
            : scheme.onPrimaryContainer;

    final content = isError
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, color: foreground),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(message['text'] ?? '',
                          style: TextStyle(color: foreground)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _thinking ? null : () => _retry(message),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: foreground,
                    side: BorderSide(color: foreground),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            )
          : Text(message['text'] ?? '', style: TextStyle(color: foreground));
    // Replies and errors are announced when they appear; the user's own bubble is not.
    return _bubbleShell(
      context,
      alignRight: isUser,
      color: background,
      child: isUser ? content : Semantics(liveRegion: true, child: content),
    );
  }

  Widget _thinkingBubble(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _bubbleShell(
      context,
      alignRight: false,
      color: scheme.primaryContainer,
      child: Semantics(
        liveRegion: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Text('Thinking…',
                style: TextStyle(color: scheme.onPrimaryContainer)),
          ],
        ),
      ),
    );
  }

  Widget _bubbleShell(
    BuildContext context, {
    required bool alignRight,
    required Color color,
    required Widget child,
  }) {
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            itemCount: _messages.length + (_thinking ? 1 : 0),
            itemBuilder: (context, index) => index == _messages.length
                ? _thinkingBubble(context)
                : _bubble(context, _messages[index]),
          ),
        ),
        Container(
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  // Well under the server's 2000 limit: Dart counts characters, the server code points.
                  inputFormatters: [LengthLimitingTextInputFormatter(1000)],
                  decoration: InputDecoration(
                    hintText: 'Ask about your nutrition...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Send message',
                onPressed: _thinking ? null : _sendMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

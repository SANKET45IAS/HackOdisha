import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../widgets/bubble.dart';
import '../main.dart'; // 👈 get BACKEND_URL here

const platform = MethodChannel('com.example.frontend/overlay');

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool bubbleOn = false;
  String defaultTone = 'Casual';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    platform.setMethodCallHandler(_handleNative);
  }

  Future<void> _handleNative(MethodCall call) async {
    if (call.method == 'onNewMessage') {
      final args = call.arguments as Map?;
      final String text = args?['text'] ?? '';
      if (text.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SuggestionScreen(
              contextText: text,
              defaultTone: defaultTone,
            ),
          ),
        );
      }
    }
  }

  _loadPrefs() async {
    final sp = await SharedPreferences.getInstance();
    setState(() => defaultTone = sp.getString('defaultTone') ?? 'Casual');
  }

  _toggleOverlay(bool val) async {
    setState(() => bubbleOn = val);
    try {
      if (val) {
        await platform.invokeMethod('startOverlay');
      } else {
        await platform.invokeMethod('stopOverlay');
      }
    } on PlatformException catch (e) {
      Fluttertoast.showToast(msg: 'Platform error: ${e.message}');
    }
  }

  _openSettings() async {
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String sel = defaultTone;
        return AlertDialog(
          title: Text('Default Tone'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: ['Formal', 'Casual', 'Happy', 'Angry', 'Funny']
                .map((t) => RadioListTile(
              value: t,
              groupValue: sel,
              title: Text(t),
              onChanged: (v) {
                sel = v as String;
                setState(() => sel = v);
              },
            ))
                .toList(),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, null),
                child: Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, sel),
                child: Text('Save'))
          ],
        );
      },
    );
    if (res != null) {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('defaultTone', res);
      setState(() => defaultTone = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('AI Reply Bubble')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          SwitchListTile(
            title: Text('Enable floating bubble (needs Overlay permission)'),
            value: bubbleOn,
            onChanged: _toggleOverlay,
          ),
          ListTile(
            title: Text('Default tone'),
            subtitle: Text(defaultTone),
            trailing: Icon(Icons.edit),
            onTap: _openSettings,
          ),
          SizedBox(height: 20),
          Text(
              'When the bubble is active, open a chat app. Tap the bubble to get suggestions.'),
          SizedBox(height: 20),
          BubbleWidget(onTap: () {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => SuggestionScreen(
                      contextText: 'Hello, this is a test message',
                      defaultTone: defaultTone,
                    )));
          })
        ]),
      ),
    );
  }
}

class SuggestionScreen extends StatefulWidget {
  final String contextText;
  final String defaultTone;
  SuggestionScreen({required this.contextText, required this.defaultTone});

  @override
  State<SuggestionScreen> createState() => _SuggestionScreenState();
}

class _SuggestionScreenState extends State<SuggestionScreen> {
  List<String> suggestions = [];
  bool loading = false;
  String tone = '';

  @override
  void initState() {
    super.initState();
    tone = widget.defaultTone;
    _generate();
  }

  _generate() async {
    setState(() => loading = true);
    final url = '$BACKEND_URL/api/ai/generate';

    try {
      // 1. Get userId from SharedPreferences
      final sp = await SharedPreferences.getInstance();
      final userId = sp.getString('userId');

      // 2. Build request body with userId
      final resp = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': userId,                     // 👈 added
          'context': widget.contextText,
          'tone': tone,
          'variants': 3
        }),
      );

      // 3. Handle response
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        setState(() =>
        suggestions = List<String>.from(data['suggestions'] ?? []));
      } else {
        setState(() => suggestions = ['Failed to generate']);
      }
    } catch (e) {
      setState(() => suggestions = ['Network / backend error']);
    } finally {
      setState(() => loading = false);
    }
  }
  _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    Fluttertoast.showToast(msg: 'Copied to clipboard. Paste in chat.');
  }

  _editAndCopy(String original) {
    final controller = TextEditingController(text: original);
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Edit & Copy'),
          content: TextField(controller: controller, maxLines: 4),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel')),
            TextButton(
                onPressed: () {
                  _copy(controller.text);
                  Navigator.pop(ctx);
                },
                child: Text('Copy'))
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Suggestions')),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: loading
            ? Center(child: CircularProgressIndicator())
            : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Context:'),
            SizedBox(height: 6),
            Text(widget.contextText,
                style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Row(children: [
              Text('Tone:'),
              SizedBox(width: 8),
              DropdownButton<String>(
                value: tone,
                items: ['Formal', 'Casual', 'Happy', 'Angry', 'Funny']
                    .map((t) =>
                    DropdownMenuItem(child: Text(t), value: t))
                    .toList(),
                onChanged: (v) {
                  setState(() => tone = v!);
                  _generate();
                },
              ),
            ]),
            SizedBox(height: 12),
            Expanded(
                child: ListView(
                  children: suggestions
                      .map((s) => Card(
                      child: ListTile(
                        title: Text(s),
                        trailing: PopupMenuButton(
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                  child: Text('Copy'), value: 'copy'),
                              PopupMenuItem(
                                  child: Text('Edit & Copy'),
                                  value: 'edit')
                            ],
                            onSelected: (v) {
                              if (v == 'copy') _copy(s);
                              if (v == 'edit') _editAndCopy(s);
                            }),
                      )))
                      .toList(),
                )),
            ElevatedButton(onPressed: _generate, child: Text('Regenerate')),
          ],
        ),
      ),
    );
  }
}

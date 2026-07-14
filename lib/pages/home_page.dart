import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../data/note_repository.dart';
import '../models/note.dart';
import '../services/speech_service.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onNoteSaved;

  const HomePage({super.key, this.onNoteSaved});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final NoteRepository _repo = NoteRepository();
  final SpeechService _speech = SpeechService();
  bool _isListening = false;

  late AnimationController _pulseAnim;
  late Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseScale = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseAnim, curve: Curves.easeInOut),
    );
  }

  Future<void> _startListeningOnly() async {
    if (_isListening) return;
    setState(() => _isListening = true);
    final available = await _speech.initialize();
    if (!available) {
      setState(() => _isListening = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_speech.error ?? '语音识别初始化失败'),
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }
    await _speech.startListening(
      onPartialResult: (text) {
        _controller.text = text;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        setState(() {});
      },
      onFinalResult: (text) {
        _controller.text = text;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        setState(() {});
      },
      onDone: () {
        if (mounted) setState(() => _isListening = false);
      },
    );
  }

  void _stopListeningOnly() {
    if (!_isListening) return;
    _speech.stopListening();
    setState(() => _isListening = false);
  }

  Future<void> _addNote() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final now = DateTime.now();
    final note = Note(
      id: now.millisecondsSinceEpoch.toString(),
      rawText: text,
      createdAt: now,
      updatedAt: now,
    );

    await _repo.insert(note);
    _controller.clear();

    widget.onNoteSaved?.call();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('已记录'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseAnim.dispose();
    _speech.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Background gradient circles
            Positioned(
              top: -size.width * 0.3,
              right: -size.width * 0.2,
              child: Container(
                width: size.width * 0.8,
                height: size.width * 0.8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      cs.primary.withAlpha(25),
                      cs.primary.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: size.height * 0.15,
              left: -size.width * 0.15,
              child: Container(
                width: size.width * 0.5,
                height: size.width * 0.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      cs.tertiary.withAlpha(20),
                      cs.tertiary.withAlpha(0),
                    ],
                  ),
                ),
              ),
            ),

            // Main content
            Column(
              children: [
                // Top area: title + floating input
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.of(context).padding.top + 12,
                    20,
                    0,
                  ),
                  child: Column(
                    children: [
                      // Title
                      Row(
                        children: [
                          Text(
                            'LPM',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Note',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w300,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Floating input card
                      Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(20),
                        color: cs.surfaceContainerHighest.withAlpha(200),
                        surfaceTintColor: cs.surfaceTint,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: cs.outlineVariant.withAlpha(80),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  autofocus: true,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _addNote(),
                                  maxLines: 3,
                                  minLines: 1,
                                  decoration: InputDecoration(
                                    hintText: _isListening ? '正在聆听……' : '记点什么……',
                                    hintStyle: theme.textTheme.bodyLarge
                                        ?.copyWith(
                                      color: cs.onSurfaceVariant
                                          .withAlpha(120),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                  ),
                                ),
                              ),
                              // Confirm button
                              FilledButton(
                                onPressed: _addNote,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(44, 44),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Icon(Icons.check),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Center: big mic button
                AnimatedBuilder(
                  animation: _pulseScale,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _isListening ? _pulseScale.value : 1.0,
                      child: child,
                    );
                  },
                  child: GestureDetector(
                    onTapDown: (_) {
                      _startListeningOnly();
                    },
                    onTapUp: (_) {
                      _stopListeningOnly();
                    },
                    onTapCancel: () {
                      _stopListeningOnly();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: _isListening
                              ? [
                                  cs.error,
                                  cs.error.withAlpha(180),
                                  cs.error,
                                ]
                              : [
                                  cs.primary,
                                  cs.primary.withAlpha(150),
                                  cs.primary,
                                ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (_isListening
                                    ? cs.error
                                    : cs.primary)
                                .withAlpha(80),
                            blurRadius: _isListening ? 30 : 16,
                            spreadRadius: _isListening ? 8 : 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        size: 44,
                        color: cs.onPrimary,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Text(
                  _isListening ? '点击停止' : '点击说话',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: cs.onSurfaceVariant.withAlpha(180),
                  ),
                ),

                const Spacer(flex: 2),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

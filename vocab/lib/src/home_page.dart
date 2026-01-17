import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/word_entry.dart';
import 'inventory_page.dart';
import 'storage.dart';
import 'styles/app_colors.dart';
import 'components/action_row.dart';

class VocabHomePage extends StatefulWidget {
  const VocabHomePage({super.key});

  @override
  State<VocabHomePage> createState() => _VocabHomePageState();
}

class _VocabHomePageState extends State<VocabHomePage> {
  final Random _rng = Random();
  List<WordEntry> _words = [];
  WordEntry? _current;
  final List<WordEntry> _currentCycle = [];
  bool _revisionMode = false;
  bool _isLoading = true;
  final List<WordEntry> _history = [];
  int _historyIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadWords();
  }

  Future<void> _loadWords() async {
    _words = await VocabStorage.load();
    final mode = await VocabStorage.loadRevisionMode();
    setState(() {
      _isLoading = false;
      _revisionMode = mode;
    });
    if (_words.isNotEmpty) {
      _resetHistory();
      _initCycleAndGenerateWord();
    }
  }

  Future<void> _saveWords() async {
    await VocabStorage.save(_words);
  }

  void _initCycleAndGenerateWord() {
    if (_words.isEmpty) {
      _current = null;
      _resetHistory();
      setState(() {});
      return;
    }

    // Revision mode: only pick from viewed words, don't update lastViewedTime
    if (_revisionMode) {
      final viewedWords = _words.where((w) => w.viewed).toList();
      if (viewedWords.isEmpty) {
        _showMessage('No words to revise yet. Learn some words first!');
        return;
      }
      final selected = viewedWords[_rng.nextInt(viewedWords.length)];
      setState(() {
        _current = selected;
        _history.add(selected);
        _historyIndex = _history.length - 1;
      });
      return;
    }

    // Normal mode: Prefer unviewed words; if none, reset history and start fresh
    var candidates = _words.where((w) => !w.viewed).toList();
    if (candidates.isEmpty) {
      for (final w in _words) {
        w.viewed = false;
        w.lastViewedTime = null;
      }
      candidates = _words.toList();
      _saveWords();
    }

    candidates.shuffle(_rng);
    final selected = candidates.first;

    // Mark as viewed and update last viewed time every time it is shown
    selected.viewed = true;
    selected.lastViewedTime = DateTime.now().millisecondsSinceEpoch;
    _saveWords();

    setState(() {
      _current = selected;
      _history.add(selected);
      _historyIndex = _history.length - 1;
    });
  }

  void _resetHistory({WordEntry? seed}) {
    _history.clear();
    _historyIndex = -1;
    if (seed != null) {
      _history.add(seed);
      _historyIndex = 0;
    }
  }

  void _prevWord() {
    if (_historyIndex > 0) {
      setState(() {
        _historyIndex -= 1;
        _current = _history[_historyIndex];
      });
    }
  }

  void _nextWord() {
    if (_historyIndex >= 0 && _historyIndex < _history.length - 1) {
      setState(() {
        _historyIndex += 1;
        _current = _history[_historyIndex];
      });
      return;
    }
    _initCycleAndGenerateWord();
  }

  Future<void> _addWordsDialog() async {
    final controller = TextEditingController();
    final added = await showCupertinoModalPopup<int>(
      context: context,
      builder: (BuildContext context) {
        final viewInsets = MediaQuery.viewInsetsOf(context);
        return AnimatedPadding(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: viewInsets.bottom + 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: CupertinoPopupSurface(
                isSurfacePainted: true,
                child: Container(
                  color: AppColors.card,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Add Word(s)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 160,
                        child: CupertinoTextField(
                          controller: controller,
                          placeholder:
                              'Enter words separated by spaces or newlines',
                          keyboardType: TextInputType.multiline,
                          textAlignVertical: TextAlignVertical.top,
                          maxLines: null,
                          magnifierConfiguration:
                              TextMagnifierConfiguration.disabled,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          placeholderStyle: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                          ),
                          cursorColor: AppColors.primaryText,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.cardOutline),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ActionRow(
                        label: 'Add',
                        color: AppColors.primaryText,
                        onTap: () {
                          final raw = controller.text;
                          final n = _addWordsFromInput(raw);
                          Navigator.of(context).pop(n);
                        },
                      ),
                      const SizedBox(height: 4),
                      ActionRow(
                        label: 'Cancel',
                        color: AppColors.secondaryText,
                        onTap: () => Navigator.of(context).pop(null),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (added != null && added > 0) {
      if (mounted) {
        _showMessage('Added $added word(s)');
      }
      if (_current == null) {
        _initCycleAndGenerateWord();
      } else {
        if (_currentCycle.isEmpty) {
          _initCycleAndGenerateWord();
        }
      }
      setState(() {});
    } else if (added == 0 && mounted) {
      _showMessage('No new words added');
    }
  }

  int _addWordsFromInput(String input) {
    if (input.trim().isEmpty) return 0;
    final parts = input
        .split(RegExp(r"\s+"))
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 0;
    final existingLower = _words.map((w) => w.word.toLowerCase()).toSet();
    var added = 0;
    for (final p in parts) {
      if (existingLower.contains(p)) continue;
      _words.add(WordEntry(word: p));
      existingLower.add(p);
      added++;
    }
    if (added > 0) _saveWords();
    return added;
  }

  void _showMenu() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
          child: CupertinoPopupSurface(
            isSurfacePainted: true,
            child: Container(
              color: AppColors.card,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Menu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(height: 1, color: AppColors.cardOutline),
                  const SizedBox(height: 8),
                  ActionRow(
                    label: 'Add Word(s)',
                    color: AppColors.primaryText,
                    onTap: () {
                      Navigator.pop(ctx);
                      _addWordsDialog();
                    },
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      setState(() => _revisionMode = !_revisionMode);
                      // Close the popup before any awaits to avoid using ctx after an async gap
                      Navigator.pop(ctx);
                      await VocabStorage.saveRevisionMode(_revisionMode);
                      _resetHistory();
                      if (_words.isNotEmpty) {
                        _initCycleAndGenerateWord();
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Revision mode',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w300,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 19,
                            height: 19,
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: AppColors.primaryText, width: 0.8),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: _revisionMode
                                ? const Icon(
                                    CupertinoIcons.check_mark,
                                    size: 14,
                                    color: AppColors.primaryText,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  ActionRow(
                    label: 'Inventory',
                    color: AppColors.primaryText,
                    onTap: () {
                      Navigator.pop(ctx);
                      _openInventory();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openInventory() async {
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => InventoryPage(
          words: _words,
          onEdit: _onEditAndSave,
          onEmpty: _emptyInventory,
          onResetViewed: _resetViewedStatus,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 0),
      ),
    );
    if (_words.isNotEmpty) {
      if (_current != null && _words.contains(_current!)) {
        _resetHistory(seed: _current!);
      } else {
        _resetHistory();
        _initCycleAndGenerateWord();
      }
    } else {
      _current = null;
      _resetHistory();
    }
    setState(() {});
    _saveWords();
  }

  void _resetViewedStatus() {
    setState(() {
      for (final w in _words) {
        w.viewed = false;
        w.lastViewedTime = null;
      }
      _currentCycle.clear();
    });
    _saveWords();
  }

  void _onEditAndSave() {
    _saveWords();
    setState(() {});
  }

  void _emptyInventory() {
    setState(() {
      _words.clear();
      _current = null;
      _currentCycle.clear();
    });
    _resetHistory();
    _saveWords();
  }

  Future<void> _launchUrl(String word) async {
    final encoded = Uri.encodeComponent(word);
    final url = Uri.parse('https://www.google.com/search?q=define+$encoded');
    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        _showMessage('Could not open browser for "$word"');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Could not open browser for "$word"');
      }
    }
  }

  Future<void> _showMessage(String text) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
          child: CupertinoPopupSurface(
            isSurfacePainted: true,
            child: Container(
              color: AppColors.card,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        height: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(height: 1, color: AppColors.cardOutline),
                  const SizedBox(height: 8),
                  ActionRow(
                    label: 'OK',
                    color: AppColors.primaryText,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      resizeToAvoidBottomInset: false,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.background,
        border: const Border(
          bottom: BorderSide(color: AppColors.cardOutline, width: 0.5),
        ),
        trailing: Padding(
          padding: const EdgeInsets.only(right: 0, top: 2),
          child: Transform.translate(
            offset: const Offset(10, 0),
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showMenu,
              child: const Icon(
                CupertinoIcons.ellipsis_vertical,
                size: 18,
                color: AppColors.primaryText,
              ),
            ),
          ),
        ),
      ),
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (_words.isNotEmpty) {
              _nextWord();
            }
          },
          onVerticalDragEnd: (details) {
            if (details.primaryVelocity != null) {
              final v = details.primaryVelocity!;
              if (v < -500) {
                if (_words.isNotEmpty) {
                  _nextWord();
                }
              } else if (v > 500) {
                if (_words.isNotEmpty) {
                  _prevWord();
                }
              }
            }
          },
          child: SizedBox.expand(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -20),
                child: _buildWordDisplay(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWordDisplay() {
    if (_isLoading) {
      return const SizedBox.shrink();
    }
    
    if (_words.isEmpty) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.book, size: 40, color: AppColors.secondaryText),
          SizedBox(height: 8),
          Text(
            'No words yet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      );
    }

    final displayed = _current;
    final text = displayed?.word ?? 'Tap to start';

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 18,
          color: AppColors.primaryText,
          fontWeight: FontWeight.w300,
          letterSpacing: 0.4,
          height: 1.1,
        ),
      ),
    );
  }
}

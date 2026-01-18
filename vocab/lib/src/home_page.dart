import 'dart:async';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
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

class _VocabHomePageState extends State<VocabHomePage> with WidgetsBindingObserver {
  // Use late final for RNG to ensure single instance
  late final Random _rng;
  
  List<WordEntry> _words = [];
  WordEntry? _current;
  final List<WordEntry> _currentCycle = [];
  bool _revisionMode = false;
  bool _isLoading = true;
  final List<WordEntry> _history = [];
  int _historyIndex = -1;
  
  // Safety flags to prevent race conditions and use-after-dispose
  bool _disposed = false;
  bool _isProcessing = false;
  bool _isSaving = false;
  
  // Debounce timers
  Timer? _saveDebounceTimer;
  
  // Constants for safety limits
  static const int _maxHistorySize = 1000;
  static const int _maxWordsToAdd = 10000;

  @override
  void initState() {
    super.initState();
    _rng = Random();
    WidgetsBinding.instance.addObserver(this);
    _loadWords();
  }

  @override
  void dispose() {
    _disposed = true;
    _saveDebounceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Save when app goes to background
    if (state == AppLifecycleState.paused || 
        state == AppLifecycleState.inactive) {
      _saveWordsImmediate();
    }
  }
  
  /// Safe setState that checks if widget is still mounted
  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) {
      setState(fn);
    }
  }

  Future<void> _loadWords() async {
    if (_disposed) return;
    
    try {
      final words = await VocabStorage.load();
      final mode = await VocabStorage.loadRevisionMode();
      
      if (_disposed) return;
      
      // Filter out invalid entries
      final validWords = words.where((w) => w.isValid).toList();
      
      _safeSetState(() {
        _words = validWords;
        _isLoading = false;
        _revisionMode = mode;
      });
      
      if (_words.isNotEmpty) {
        _resetHistory();
        _initCycleAndGenerateWord();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_loadWords error: $e');
      if (!_disposed) {
        _safeSetState(() => _isLoading = false);
      }
    }
  }

  /// Debounced save to prevent excessive disk writes
  Future<void> _saveWords() async {
    if (_disposed) return;
    
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      _saveWordsImmediate();
    });
  }
  
  /// Immediate save without debounce
  Future<void> _saveWordsImmediate() async {
    if (_disposed || _isSaving) return;
    
    _isSaving = true;
    try {
      // Create a copy to avoid concurrent modification
      final wordsCopy = List<WordEntry>.from(_words);
      await VocabStorage.save(wordsCopy);
    } catch (e) {
      if (kDebugMode) debugPrint('_saveWords error: $e');
    } finally {
      _isSaving = false;
    }
  }

  void _initCycleAndGenerateWord() {
    if (_disposed) return;
    
    if (_words.isEmpty) {
      _current = null;
      _resetHistory();
      _safeSetState(() {});
      return;
    }

    try {
      // Revision mode: only pick from viewed words, don't update lastViewedTime
      if (_revisionMode) {
        final viewedWords = _words.where((w) => w.viewed && w.isValid).toList();
        if (viewedWords.isEmpty) {
          _showMessage('No words to revise yet. Learn some words first!');
          return;
        }
        final selected = viewedWords[_rng.nextInt(viewedWords.length)];
        _safeSetState(() {
          _current = selected;
          _addToHistory(selected);
        });
        return;
      }

      // Normal mode: Prefer unviewed words; if none, reset history and start fresh
      var candidates = _words.where((w) => !w.viewed && w.isValid).toList();
      if (candidates.isEmpty) {
        for (final w in _words) {
          w.viewed = false;
          w.lastViewedTime = null;
        }
        candidates = _words.where((w) => w.isValid).toList();
        _saveWords();
      }

      if (candidates.isEmpty) {
        _safeSetState(() => _current = null);
        return;
      }

      candidates.shuffle(_rng);
      final selected = candidates.first;

      // Mark as viewed and update last viewed time every time it is shown
      selected.viewed = true;
      selected.lastViewedTime = DateTime.now().millisecondsSinceEpoch;
      _saveWords();

      _safeSetState(() {
        _current = selected;
        _addToHistory(selected);
      });
    } catch (e) {
      if (kDebugMode) debugPrint('_initCycleAndGenerateWord error: $e');
    }
  }
  
  /// Adds entry to history with size limit enforcement
  void _addToHistory(WordEntry entry) {
    _history.add(entry);
    _historyIndex = _history.length - 1;
    
    // Enforce history size limit
    if (_history.length > _maxHistorySize) {
      _history.removeRange(0, _history.length - _maxHistorySize);
      _historyIndex = _history.length - 1;
    }
  }

  void _resetHistory({WordEntry? seed}) {
    _history.clear();
    _historyIndex = -1;
    if (seed != null && seed.isValid) {
      _history.add(seed);
      _historyIndex = 0;
    }
  }

  void _prevWord() {
    if (_disposed || _isProcessing) return;
    
    if (_historyIndex > 0 && _historyIndex <= _history.length) {
      _safeSetState(() {
        _historyIndex -= 1;
        if (_historyIndex < _history.length) {
          _current = _history[_historyIndex];
        }
      });
    }
  }

  void _nextWord() {
    if (_disposed || _isProcessing) return;
    
    if (_historyIndex >= 0 && _historyIndex < _history.length - 1) {
      _safeSetState(() {
        _historyIndex += 1;
        _current = _history[_historyIndex];
      });
      return;
    }
    _initCycleAndGenerateWord();
  }


  Future<void> _addWordsDialog() async {
    if (_disposed || _isProcessing) return;
    
    _isProcessing = true;
    final controller = TextEditingController();
    
    try {
      final added = await showCupertinoModalPopup<int>(
        context: context,
        builder: (BuildContext dialogContext) {
          final viewInsets = MediaQuery.viewInsetsOf(dialogContext);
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
                            maxLength: 50000, // Limit input size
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
                            Navigator.of(dialogContext).pop(n);
                          },
                        ),
                        const SizedBox(height: 4),
                        ActionRow(
                          label: 'Cancel',
                          color: AppColors.secondaryText,
                          onTap: () => Navigator.of(dialogContext).pop(null),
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
      
      controller.dispose();
      
      if (_disposed) return;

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
        _safeSetState(() {});
      } else if (added == 0 && mounted) {
        _showMessage('No new words added');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_addWordsDialog error: $e');
      controller.dispose();
    } finally {
      _isProcessing = false;
    }
  }

  int _addWordsFromInput(String input) {
    try {
      if (input.trim().isEmpty) return 0;
      
      // Limit input size
      final safeInput = input.length > 100000 
          ? input.substring(0, 100000) 
          : input;
      
      final parts = safeInput
          .split(RegExp(r"\s+"))
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.isNotEmpty && s.length <= WordEntry.maxWordLength)
          .take(_maxWordsToAdd)
          .toList();
          
      if (parts.isEmpty) return 0;
      
      final existingLower = _words.map((w) => w.word.toLowerCase()).toSet();
      var added = 0;
      
      for (final p in parts) {
        if (existingLower.contains(p)) continue;
        
        final entry = WordEntry(word: p);
        if (!entry.isValid) continue;
        
        _words.add(entry);
        existingLower.add(p);
        added++;
        
        // Safety limit on total words
        if (_words.length >= 50000) break;
      }
      
      if (added > 0) _saveWords();
      return added;
    } catch (e) {
      if (kDebugMode) debugPrint('_addWordsFromInput error: $e');
      return 0;
    }
  }

  void _showMenu() {
    if (_disposed || _isProcessing) return;
    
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
                    onTap: () {
                      if (_disposed) return;
                      _safeSetState(() => _revisionMode = !_revisionMode);
                      // Close the popup before any awaits to avoid using ctx after an async gap
                      Navigator.pop(ctx);
                      _handleRevisionModeChange();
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
  
  /// Handles revision mode toggle with proper async handling
  Future<void> _handleRevisionModeChange() async {
    if (_disposed) return;
    
    try {
      await VocabStorage.saveRevisionMode(_revisionMode);
      if (_disposed) return;
      
      _resetHistory();
      if (_words.isNotEmpty) {
        _initCycleAndGenerateWord();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_handleRevisionModeChange error: $e');
    }
  }

  Future<void> _openInventory() async {
    if (_disposed || _isProcessing) return;
    
    _isProcessing = true;
    
    try {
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
      
      if (_disposed) return;
      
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
      _safeSetState(() {});
      _saveWords();
    } catch (e) {
      if (kDebugMode) debugPrint('_openInventory error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  void _resetViewedStatus() {
    if (_disposed) return;
    
    _safeSetState(() {
      for (final w in _words) {
        w.viewed = false;
        w.lastViewedTime = null;
      }
      _currentCycle.clear();
    });
    _saveWords();
  }

  void _onEditAndSave() {
    if (_disposed) return;
    _saveWords();
    _safeSetState(() {});
  }

  void _emptyInventory() {
    if (_disposed) return;
    
    _safeSetState(() {
      _words.clear();
      _current = null;
      _currentCycle.clear();
    });
    _resetHistory();
    _saveWords();
  }

  /// Launches URL to search for word definition.
  /// Kept for potential future use.
  Future<void> _launchUrl(String word) async {
    if (_disposed || word.isEmpty) return;
    
    try {
      // Sanitize and encode the word
      final safeWord = word.length > 100 ? word.substring(0, 100) : word;
      final encoded = Uri.encodeComponent(safeWord);
      final url = Uri.parse('https://www.google.com/search?q=define+$encoded');
      
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication)
          .timeout(const Duration(seconds: 10));
          
      if (!ok && mounted && !_disposed) {
        _showMessage('Could not open browser for "$safeWord"');
      }
    } on TimeoutException {
      if (mounted && !_disposed) {
        _showMessage('Browser launch timed out');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_launchUrl error: $e');
      if (mounted && !_disposed) {
        _showMessage('Could not open browser');
      }
    }
  }

  Future<void> _showMessage(String text) {
    if (_disposed || !mounted) return Future.value();
    
    // Sanitize text
    final safeText = text.length > 500 ? '${text.substring(0, 500)}...' : text;
    
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext dialogContext) => Center(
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
                      safeText,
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
                    onTap: () => Navigator.of(dialogContext).pop(),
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
              onPressed: _disposed ? null : _showMenu,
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
            if (!_disposed && _words.isNotEmpty) {
              _nextWord();
            }
          },
          onVerticalDragEnd: (details) {
            if (_disposed) return;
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
    String text = 'Tap to start';
    
    if (displayed != null && displayed.isValid) {
      // Truncate extremely long words for display
      final word = displayed.word;
      text = word.length > 200 ? '${word.substring(0, 200)}...' : word;
    }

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

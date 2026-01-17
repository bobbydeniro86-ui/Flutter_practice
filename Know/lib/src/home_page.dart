import 'dart:math';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'models/word_entry.dart';
import 'models/word_list.dart';
import 'inventory_page.dart';
import 'storage.dart';

class VocabHomePage extends StatefulWidget {
  const VocabHomePage({super.key});

  @override
  State<VocabHomePage> createState() => _VocabHomePageState();
}

class _VocabHomePageState extends State<VocabHomePage> {
  final Random _rng = Random();
  List<WordList> _lists = [];
  WordList? _selectedList;
  WordEntry? _current;
  List<WordEntry> _currentCycle = [];
  bool _isDropdownOpen = false;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    _lists = await VocabStorage.load();
    // Sort lists by creation date (oldest first)
    _lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Try to restore the last selected list
    if (_lists.isNotEmpty) {
      final lastSelectedId = await VocabStorage.loadSelectedListId();
      if (lastSelectedId != null) {
        _selectedList = _lists.firstWhere(
          (list) => list.id == lastSelectedId,
          orElse: () => _lists.first,
        );
      } else {
        _selectedList = _lists.first;
      }
    }
    setState(() {});
    if (_selectedList != null && _selectedList!.words.isNotEmpty) {
      _initCycleAndGenerateWord();
    }
  }

  Future<void> _saveLists() async {
    await VocabStorage.save(_lists);
  }

  void _initCycleAndGenerateWord() {
    if (_selectedList == null || _selectedList!.words.isEmpty) {
      _currentCycle.clear();
      _current = null;
      setState(() {});
      return;
    }
    if (_currentCycle.isEmpty) {
      _currentCycle = _selectedList!.words.toList()..shuffle(_rng);
    }
    final selected = _currentCycle.removeAt(0);
    setState(() {
      _current = selected;
    });
  }

  Future<void> _createNewListDialog() async {
    final controller = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Create New List',
            style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15)),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Enter list name',
            ),
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54, fontSize: 14)),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('List name cannot be empty',
                        style: TextStyle(color: Colors.black)),
                    backgroundColor: Colors.white,
                    duration: Duration(seconds: 1),
                  ),
                );
                return;
              }
              if (_lists.any(
                  (list) => list.name.toLowerCase() == name.toLowerCase())) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('A list with this name already exists',
                        style: TextStyle(color: Colors.black)),
                    backgroundColor: Colors.white,
                    duration: Duration(seconds: 1),
                  ),
                );
                return;
              }
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Create', style: TextStyle(fontSize: 14)),
          ),
        ],
        actionsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      ),
    );

    if (created == true) {
      final name = controller.text.trim();
      if (name.isEmpty) return;

      final newList = WordList(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        createdAt: DateTime.now(),
      );

      setState(() {
        _lists.add(newList);
        _lists.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        _selectedList = newList;
        _current = null;
        _currentCycle.clear();
      });
      await _saveLists();
      await VocabStorage.saveSelectedListId(newList.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('List "$name" created',
                style: const TextStyle(color: Colors.black)),
            backgroundColor: Colors.white,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _addWordsDialog() async {
    if (_selectedList == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create a list first',
              style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    final controller = TextEditingController();
    final added = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Add Word(s)',
            style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15)),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Enter items (one per line)',
            ),
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(0),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54, fontSize: 14)),
          ),
          ElevatedButton(
            onPressed: () {
              final raw = controller.text;
              final n = _addWordsFromInput(raw);
              Navigator.of(ctx).pop(n);
            },
            child: const Text('Add', style: TextStyle(fontSize: 14)),
          ),
        ],
        actionsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      ),
    );

    if (added != null && added > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $added word(s)',
              style: const TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          duration: const Duration(seconds: 1),
        ),
      );
      if (_current == null) {
        _initCycleAndGenerateWord();
      } else {
        if (_currentCycle.isEmpty) {
          _initCycleAndGenerateWord();
        }
      }
      setState(() {});
    }
  }

  int _addWordsFromInput(String input) {
    if (input.trim().isEmpty || _selectedList == null) return 0;
    final parts = input
        .split('\n')
        .map((s) {
          // Remove trailing and leading spaces
          s = s.trim();
          // Remove trailing full stop if present
          if (s.endsWith('.')) {
            s = s.substring(0, s.length - 1).trim();
          }
          // Capitalize first letter
          if (s.isNotEmpty) {
            s = s[0].toUpperCase() + s.substring(1);
          }
          return s;
        })
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 0;
    final existingSet =
        _selectedList!.words.map((w) => w.word.toLowerCase()).toSet();
    var added = 0;
    for (final p in parts) {
      if (existingSet.contains(p.toLowerCase())) continue;
      _selectedList!.words.add(WordEntry(word: p));
      existingSet.add(p.toLowerCase());
      added++;
    }
    if (added > 0) _saveLists();
    return added;
  }

  Future<void> _openInventory() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InventoryPage(
          selectedList: _selectedList,
          allLists: _lists,
          onEdit: _onEditAndSave,
          onEmpty: _emptyInventory,
        ),
      ),
    );
    // Refresh state to reflect any changes made in inventory
    if (_selectedList != null) {
      // Check if selected list still exists
      if (!_lists.contains(_selectedList)) {
        _selectedList = _lists.isNotEmpty ? _lists.first : null;
        VocabStorage.saveSelectedListId(_selectedList?.id);
        _current = null;
        _currentCycle.clear();
      } else if (_selectedList!.words.isEmpty) {
        // If all words were deleted, reset current word
        _current = null;
        _currentCycle.clear();
      } else if (_current != null && !_selectedList!.words.contains(_current)) {
        // If current word was deleted, clear it and the cycle
        _current = null;
        _currentCycle.clear();
      }
    }
    setState(() {});
    _saveLists();
  }

  void _onEditAndSave() {
    _saveLists();
    setState(() {});
  }

  void _emptyInventory() {
    setState(() {
      if (_selectedList != null) {
        _lists.remove(_selectedList);
        _selectedList = _lists.isNotEmpty ? _lists.first : null;
        _current = null;
        _currentCycle.clear();
      }
    });
    VocabStorage.saveSelectedListId(_selectedList?.id);
    _saveLists();
  }

  Future<void> _launchUrl(String word) async {
    final url = Uri.parse('https://www.google.com/search?q=define+$word');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  Future<void> _exportAllData() async {
    if (_lists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('No lists to export', style: TextStyle(color: Colors.black)),
          backgroundColor: Colors.white,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    try {
      // Convert all lists to JSON
      final jsonData = jsonEncode(_lists.map((l) => l.toJson()).toList());
      final prettyJson = const JsonEncoder.withIndent('  ').convert(
        _lists.map((l) => l.toJson()).toList(),
      );

      // Create a text representation
      final buffer = StringBuffer();
      buffer.writeln('KNOW APP - DATA BACKUP');
      buffer.writeln('Generated: ${DateTime.now()}');
      buffer.writeln('Total Lists: ${_lists.length}');
      buffer.writeln('\n' + '=' * 50 + '\n');

      for (var list in _lists) {
        buffer.writeln('List: ${list.name}');
        buffer.writeln('Created: ${list.createdAt}');
        buffer.writeln('Items: ${list.words.length}');
        buffer.writeln();
        for (var word in list.words) {
          buffer.writeln('  - ${word.word}');
        }
        buffer.writeln('\n' + '-' * 50 + '\n');
      }

      buffer.writeln('\n' + '=' * 50);
      buffer.writeln('RAW JSON DATA (for restore):');
      buffer.writeln('=' * 50 + '\n');
      buffer.writeln(prettyJson);

      // Share as PDF
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) => [
            pw.Paragraph(
              text: buffer.toString(),
              style: const pw.TextStyle(fontSize: 10),
            )
          ],
        ),
      );

      final bytes = await doc.save();
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'know_backup_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported ${_lists.length} lists',
                style: const TextStyle(color: Colors.black)),
            backgroundColor: Colors.white,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e',
                style: const TextStyle(color: Colors.black)),
            backgroundColor: Colors.white,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        actions: [
          // IconButton(
          //   onPressed: _exportAllData,
          //   icon: const Icon(Icons.upload_file),
          //   tooltip: 'Export All Lists',
          // ),
          IconButton(
            onPressed: _openInventory,
            icon: const Icon(Icons.menu),
            tooltip: 'Word Inventory',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 0.0, 0.0, 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildListDropdown(),
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildWordDisplay(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(right: 20.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (_selectedList != null &&
                                _selectedList!.words.isNotEmpty)
                            ? _initCycleAndGenerateWord
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          side: BorderSide(
                              color: (_selectedList == null ||
                                      _selectedList!.words.isEmpty)
                                  ? Colors.white12
                                  : Colors.white38,
                              width: 1.0),
                          foregroundColor: (_selectedList == null ||
                                  _selectedList!.words.isEmpty)
                              ? Colors.white24
                              : Colors.white70,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5)),
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.w400, fontSize: 14),
                        ),
                        child: const Text('Next Word'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _addWordsDialog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          side: const BorderSide(
                              color: Colors.white38, width: 1.0),
                          foregroundColor: Colors.white70,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5)),
                          textStyle: const TextStyle(
                              fontWeight: FontWeight.w400, fontSize: 14),
                        ),
                        child: const Text('Add Word(s)'),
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

  Widget _buildListDropdown() {
    final dropdownBorderColor = Colors.white.withOpacity(0.2);

    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final buttonWidth = constraints.maxWidth;

              return PopupMenuButton<WordList>(
                color: Colors.grey[900],
                offset: const Offset(0, 45),
                constraints: BoxConstraints(
                  minWidth: buttonWidth,
                  maxWidth: buttonWidth,
                ),
                onOpened: () => setState(() => _isDropdownOpen = true),
                onCanceled: () => setState(() => _isDropdownOpen = false),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: dropdownBorderColor,
                      width: 0.8,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectedList?.name ?? 'Select a list',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _selectedList == null
                                ? Colors.white54
                                : Colors.white,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _isDropdownOpen ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          size: 20,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                itemBuilder: (context) {
                  return _lists.map((list) {
                    final isSelected = list == _selectedList;
                    return PopupMenuItem<WordList>(
                      value: list,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          highlightColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                list.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Icon(
                                  Icons.check,
                                  size: 18,
                                  color: Colors.white.withOpacity(0.6),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList();
                },
                onSelected: (WordList newList) {
                  setState(() => _isDropdownOpen = false);
                  if (newList != _selectedList) {
                    setState(() {
                      _selectedList = newList;
                      _current = null;
                      _currentCycle.clear();
                    });
                    VocabStorage.saveSelectedListId(newList.id);
                    if (_selectedList!.words.isNotEmpty) {
                      _initCycleAndGenerateWord();
                    }
                  }
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 3.0, left: 0.0),
          child: IconButton(
            onPressed: _createNewListDialog,
            icon: const Icon(Icons.add),
            iconSize: 20,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
      ],
    );
  }

  Widget _buildWordDisplay() {
    if (_selectedList == null) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_stories, size: 40, color: Colors.white24),
          SizedBox(height: 8),
          Text('Create a list to get started',
              style: TextStyle(fontSize: 16, color: Colors.white24)),
        ],
      );
    }

    if (_selectedList!.words.isEmpty) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_stories, size: 40, color: Colors.white24),
          SizedBox(height: 8),
          Text('No words in this list yet',
              style: TextStyle(fontSize: 16, color: Colors.white24)),
        ],
      );
    }

    final displayed = _current;
    final text = displayed?.word ?? 'Tap "Next Word"';
    final isWordAvailable = displayed != null;

    return InkWell(
      onTap: isWordAvailable ? () => _launchUrl(displayed.word) : null,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            color: Colors.white,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.4,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

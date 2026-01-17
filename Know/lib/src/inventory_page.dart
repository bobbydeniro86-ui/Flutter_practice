import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'models/word_entry.dart';
import 'models/word_list.dart';

class InventoryPage extends StatefulWidget {
  final WordList? selectedList;
  final List<WordList> allLists;
  final VoidCallback onEdit;
  final VoidCallback onEmpty;

  const InventoryPage({
    super.key,
    required this.selectedList,
    required this.allLists,
    required this.onEdit,
    required this.onEmpty,
  });

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  @override
  Widget build(BuildContext context) {
    final words = widget.selectedList?.words ?? [];
    final sortedWords = words.toList()
      ..sort((a, b) => a.word.compareTo(b.word));

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(
          widget.selectedList?.name ?? 'No List Selected',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 10, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Edit List Name',
            icon: const Icon(Icons.edit, color: Colors.white60, size: 18),
            onPressed: _editListName,
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 10, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Copy All Words',
            icon: const Icon(Icons.copy, color: Colors.white60, size: 16),
            onPressed: _copyAllWords,
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 10, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Download as PDF',
            icon: const Icon(Icons.download, color: Colors.white60, size: 20),
            onPressed: _downloadAllWords,
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 10, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Delete List',
            icon: const Icon(Icons.delete_forever,
                color: Colors.redAccent, size: 20),
            onPressed: _showDeleteListConfirm,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          if (widget.selectedList != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Total: ${sortedWords.length}',
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ),
            ),
          Expanded(
            child: sortedWords.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    itemCount: sortedWords.length,
                    itemBuilder: (ctx, index) {
                      return _buildWordTile(sortedWords[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inbox_outlined,
            size: 40,
            color: Colors.white24,
          ),
          const SizedBox(height: 8),
          Text(
            widget.selectedList == null
                ? 'No list selected'
                : 'No words in this list yet',
            style: const TextStyle(fontSize: 16, color: Colors.white24),
          ),
        ],
      ),
    );
  }

  Widget _buildWordTile(WordEntry w) {
    return GestureDetector(
      onTap: () => _showOptionsDialog(context, w),
      child: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
                color: Color.fromRGBO(255, 255, 255, 0.07), width: 0.5),
          ),
        ),
        child: Text(
          w.word,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  void _editListName() async {
    if (widget.selectedList == null) return;

    final controller = TextEditingController(text: widget.selectedList!.name);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Edit List Name',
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
              if (widget.allLists.any((list) =>
                  list.id != widget.selectedList!.id &&
                  list.name.toLowerCase() == name.toLowerCase())) {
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
            child: const Text('Save', style: TextStyle(fontSize: 14)),
          ),
        ],
        actionsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      ),
    );

    if (result == true) {
      final newName = controller.text.trim();
      if (newName.isNotEmpty) {
        setState(() {
          widget.selectedList!.name = newName;
        });
        widget.onEdit();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('List renamed to "$newName"',
                style: const TextStyle(color: Colors.black)),
            backgroundColor: Colors.white,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  void _copyAllWords() {
    if (widget.selectedList == null || widget.selectedList!.words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'List is empty',
            style: TextStyle(color: Colors.black),
          ),
          backgroundColor: Colors.white,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    final text = widget.selectedList!.words.map((w) => w.word).join('\n');
    Clipboard.setData(ClipboardData(text: text)).then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Copied ${widget.selectedList!.words.length} items to clipboard',
            style: const TextStyle(color: Colors.black),
          ),
          backgroundColor: Colors.white,
          duration: const Duration(seconds: 1),
        ),
      );
    });
  }

  Future<void> _downloadAllWords() async {
    if (widget.selectedList == null || widget.selectedList!.words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'List is empty',
            style: TextStyle(color: Colors.black),
          ),
          backgroundColor: Colors.white,
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    final sorted = widget.selectedList!.words.toList()
      ..sort((a, b) => a.word.compareTo(b.word));
    final text = sorted.map((w) => w.word).join('\n');
    try {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) => [
            pw.Paragraph(text: text, style: const pw.TextStyle(fontSize: 12))
          ],
        ),
      );

      final bytes = await doc.save();
      await Printing.sharePdf(
          bytes: bytes, filename: '${widget.selectedList!.name}_items.pdf');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Failed to create PDF: $e',
            style: const TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        duration: const Duration(seconds: 2),
      ));
    }
  }

  void _showDeleteListConfirm() {
    if (widget.selectedList == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Delete List?'),
        content: Text(
            'Are you sure you want to delete "${widget.selectedList!.name}" and all its words?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              widget.onEmpty();
              Navigator.pop(context); // Go back to home page
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showOptionsDialog(BuildContext context, WordEntry entry) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  entry.word,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Divider(height: 1, thickness: 0.5, color: Colors.white12),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                visualDensity: VisualDensity.compact,
                leading: const Icon(Icons.edit, size: 20),
                title: const Text('Edit Word'),
                onTap: () {
                  Navigator.pop(ctx);
                  _editWordDialog(entry);
                },
              ),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                visualDensity: VisualDensity.compact,
                leading: const Icon(Icons.delete_outline,
                    color: Colors.redAccent, size: 20),
                title: const Text('Delete Word',
                    style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteWordDialog(entry);
                },
              ),
              const Divider(height: 1, thickness: 0.5, color: Colors.white12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  void _editWordDialog(WordEntry entry) async {
    if (widget.selectedList == null) return;

    final controller = TextEditingController(text: entry.word);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Edit Word'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (result == true) {
      final newWord = controller.text.trim().toLowerCase();
      if (newWord.isEmpty) return;

      final existing = widget.selectedList!.words
          .where((w) => w != entry)
          .map((w) => w.word.toLowerCase())
          .toSet();

      if (existing.contains(newWord)) return;

      setState(() => entry.word = newWord);
      widget.onEdit();
    }
  }

  void _deleteWordDialog(WordEntry entry) async {
    if (widget.selectedList == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogTheme.backgroundColor,
        title: const Text('Delete Word?'),
        content: Text('Delete "${entry.word}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => widget.selectedList!.words.remove(entry));
      widget.onEdit();
    }
  }
}

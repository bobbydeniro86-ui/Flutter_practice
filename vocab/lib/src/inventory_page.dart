import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'models/word_entry.dart';
import 'styles/app_colors.dart';
import 'components/action_row.dart';

enum InventoryFilter { all, viewed, unviewed }

class InventoryPage extends StatefulWidget {
  const InventoryPage({
    super.key,
    required this.words,
    required this.onEdit,
    required this.onEmpty,
    required this.onResetViewed,
  });

  final List<WordEntry> words;
  final VoidCallback onEdit;
  final VoidCallback onEmpty;
  final VoidCallback onResetViewed;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String _searchQuery = '';
  InventoryFilter _filter = InventoryFilter.all;
  
  // Safety flags to prevent race conditions
  bool _disposed = false;
  bool _isProcessing = false;

  /// Safe platform check with fallback for web
  bool get _isMobile {
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      // Platform not available (e.g., web)
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Safe setState that checks if widget is still mounted
  void _safeSetState(VoidCallback fn) {
    if (!_disposed && mounted) {
      setState(fn);
    }
  }

  /// Gets filtered words with defensive null checking
  List<WordEntry> _getFilteredWords() {
    try {
      // Defensive: ensure words list is not null
      final words = widget.words;
      if (words.isEmpty) return [];
      
      // Sanitize search query
      final query = _searchQuery.toLowerCase().trim();
      
      final searchedWords = words.where((w) {
        // Defensive: handle potential null/invalid words
        if (!w.isValid) return false;
        return query.isEmpty || w.word.toLowerCase().contains(query);
      }).toList();

      List<WordEntry> filtered;
      if (_filter == InventoryFilter.viewed) {
        filtered = searchedWords.where((w) => w.viewed).toList();
        // Sort by lastViewedTime descending (most recent first)
        filtered.sort((a, b) {
          final aTime = a.lastViewedTime ?? 0;
          final bTime = b.lastViewedTime ?? 0;
          return bTime.compareTo(aTime);
        });
      } else if (_filter == InventoryFilter.unviewed) {
        filtered = searchedWords.where((w) => !w.viewed).toList();
      } else {
        filtered = searchedWords;
      }
      return filtered;
    } catch (e) {
      if (kDebugMode) debugPrint('_getFilteredWords error: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredWords = _getFilteredWords();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.background,
        border: const Border(
          bottom: BorderSide(color: AppColors.cardOutline, width: 0.5),
        ),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
              child: const Icon(
                CupertinoIcons.back,
                size: 18,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'Inventory',
              style: TextStyle(
                color: AppColors.primaryText,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _copyAllWords,
              child: const Icon(
                CupertinoIcons.doc_on_doc,
                size: 18,
                color: AppColors.primaryText,
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _downloadAllWords,
              child: const Icon(
                CupertinoIcons.cloud_download,
                size: 18,
                color: AppColors.primaryText,
              ),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _showEmptyInventoryConfirm,
              child: const Icon(
                CupertinoIcons.trash,
                size: 18,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: CupertinoTextField(
                placeholder: 'Search words...',
                onChanged: (val) => setState(() => _searchQuery = val),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                magnifierConfiguration: TextMagnifierConfiguration.disabled,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                      color: AppColors.secondaryText,
                      width: 0.5, // Lower this value to make the line thinner (e.g., 0.3 or 0.2)
                    ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
              child: Row(
                children: [
                  _buildFilterChip(InventoryFilter.all),
                  const SizedBox(width: 12),
                  _buildFilterChip(InventoryFilter.viewed),
                  const SizedBox(width: 12),
                  _buildFilterChip(InventoryFilter.unviewed),
                  const Spacer(),
                ],
              ),
            ),
            Expanded(
              child: filteredWords.isEmpty
                  ? const Center(
                      child: Text(
                        'No words',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      itemCount: filteredWords.length,
                      itemBuilder: (ctx, index) =>
                          _buildWordTile(filteredWords[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(InventoryFilter filter) {
    final isSelected = _filter == filter;
    String label;
    int count;

    try {
      if (filter == InventoryFilter.all) {
        label = 'All';
        count = widget.words.where((w) => w.isValid).length;
      } else if (filter == InventoryFilter.viewed) {
        label = 'Viewed';
        count = widget.words.where((w) => w.isValid && w.viewed).length;
      } else {
        label = 'Unviewed';
        count = widget.words.where((w) => w.isValid && !w.viewed).length;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_buildFilterChip error: $e');
      label = filter == InventoryFilter.all ? 'All' 
            : filter == InventoryFilter.viewed ? 'Viewed' : 'Unviewed';
      count = 0;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _safeSetState(() => _filter = filter),
      onLongPress:
          filter == InventoryFilter.viewed ? _showResetViewedConfirm : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: isSelected ? AppColors.primaryText : AppColors.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildWordTile(WordEntry w) {
    // Defensive: Skip invalid entries
    if (!w.isValid) {
      return const SizedBox.shrink();
    }
    
    // Show normal color in viewed section, gray in all section
    final showAsGray = w.viewed && _filter == InventoryFilter.all;
    
    // Truncate extremely long words for display
    final displayWord = w.word.length > 100 
        ? '${w.word.substring(0, 100)}...' 
        : w.word;

    return GestureDetector(
      onTap: () => _showOptionsDialog(context, w),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                displayWord,
                style: TextStyle(
                  color: showAsGray
                      ? AppColors.secondaryText
                      : AppColors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showResetViewedConfirm() {
    if (_disposed || _isProcessing) return;
    
    showCupertinoModalPopup<bool>(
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
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Reset Viewed',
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
                    label: 'Cancel',
                    color: AppColors.secondaryText,
                    onTap: () => Navigator.pop(dialogContext),
                  ),
                  const SizedBox(height: 4),
                  ActionRow(
                    label: 'Reset',
                    color: AppColors.red,
                    onTap: () {
                      Navigator.pop(dialogContext);
                      if (!_disposed) {
                        widget.onResetViewed();
                        _safeSetState(() {});
                      }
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

  void _copyAllWords() {
    if (_disposed || _isProcessing) return;
    
    if (widget.words.isEmpty) {
      _showMessage('No words to copy');
      return;
    }
    
    _isProcessing = true;
    
    try {
      // Filter out invalid words and limit size
      final validWords = widget.words
          .where((w) => w.isValid)
          .take(10000) // Limit to prevent memory issues
          .map((w) => w.word)
          .toList();
      
      if (validWords.isEmpty) {
        _showMessage('No valid words to copy');
        _isProcessing = false;
        return;
      }
      
      final text = validWords.join(' ');
      
      // Limit clipboard size to 1MB
      final safeText = text.length > 1000000 
          ? text.substring(0, 1000000) 
          : text;
      
      Clipboard.setData(ClipboardData(text: safeText)).then((_) {
        if (!_disposed && mounted) {
          _showMessage('Copied ${validWords.length} words');
        }
      }).catchError((e) {
        if (kDebugMode) debugPrint('Clipboard error: $e');
        if (!_disposed && mounted) {
          _showMessage('Failed to copy words');
        }
      }).whenComplete(() {
        _isProcessing = false;
      });
    } catch (e) {
      if (kDebugMode) debugPrint('_copyAllWords error: $e');
      _isProcessing = false;
    }
  }

  Future<void> _downloadAllWords() async {
    if (_disposed || _isProcessing) return;
    
    if (!_isMobile) {
      await _showMessage('PDF sharing is available on Android and iOS only.');
      return;
    }

    if (widget.words.isEmpty) {
      _showMessage('No words to download');
      return;
    }
    
    _isProcessing = true;
    bool sortAlpha = false;
    
    final result = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (BuildContext dialogContext) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 270),
              child: CupertinoPopupSurface(
                isSurfacePainted: true,
                child: Container(
                  color: AppColors.card,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: StatefulBuilder(
                    builder: (ctx, setStateDialog) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Download PDF',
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
                      GestureDetector(
                        onTap: () =>
                            setStateDialog(() => sortAlpha = !sortAlpha),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 19,
                                height: 19,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: AppColors.primaryText,
                                      width: 0.8),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: sortAlpha
                                    ? const Icon(
                                        CupertinoIcons.check_mark,
                                        size: 14,
                                        color: AppColors.primaryText,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Sort alphabetically',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w300,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(height: 1, color: AppColors.cardOutline),
                      const SizedBox(height: 8),
                      ActionRow(
                        label: 'Download',
                        color: AppColors.primaryText,
                        onTap: () => Navigator.of(ctx).pop(true),
                      ),
                      const SizedBox(height: 4),
                      ActionRow(
                        label: 'Cancel',
                        color: AppColors.secondaryText,
                        onTap: () => Navigator.of(ctx).pop(false),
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

    if (result != true) {
      _isProcessing = false;
      return;
    }
    
    if (_disposed) {
      _isProcessing = false;
      return;
    }

    // Filter valid words and create a safe copy
    final wordsList = widget.words
        .where((w) => w.isValid)
        .toList();
    
    if (wordsList.isEmpty) {
      _showMessage('No valid words to download');
      _isProcessing = false;
      return;
    }
    
    if (sortAlpha) {
      wordsList.sort((a, b) => a.word.compareTo(b.word));
    }

    try {
      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
          build: (context) {
            return [
              pw.Wrap(
                spacing: 2,
                runSpacing: 2,
                children: wordsList
                    .take(5000) // Limit words to prevent huge PDFs
                    .map((entry) => pw.Text(
                          // Truncate long words for PDF
                          entry.word.length > 50 
                              ? '${entry.word.substring(0, 50)}...' 
                              : entry.word,
                          style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColor.fromInt(0xFF000000)),
                        ))
                    .toList(),
              ),
            ];
          },
        ),
      );

      final pdfBytes = await doc.save()
          .timeout(const Duration(seconds: 30));
      
      if (_disposed) {
        _isProcessing = false;
        return;
      }
      
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'vocabulary_${DateTime.now().millisecondsSinceEpoch}.pdf',
      ).timeout(const Duration(seconds: 60));
    } on TimeoutException {
      if (kDebugMode) debugPrint('PDF operation timed out');
      if (mounted && !_disposed) {
        _showMessage('PDF operation timed out');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('PDF generation error: $e');
      if (mounted && !_disposed) {
        _showMessage('Error generating PDF');
      }
    } finally {
      _isProcessing = false;
    }
  }

  void _showEmptyInventoryConfirm() {
    if (_disposed || _isProcessing) return;
    
    showCupertinoModalPopup<bool>(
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
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Empty Inventory',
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
                    label: 'Cancel',
                    color: AppColors.secondaryText,
                    onTap: () => Navigator.pop(dialogContext),
                  ),
                  const SizedBox(height: 4),
                  ActionRow(
                    label: 'Delete All',
                    color: AppColors.red,
                    onTap: () {
                      Navigator.pop(dialogContext);
                      if (!_disposed) {
                        widget.onEmpty();
                        _safeSetState(() {});
                      }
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

  void _showOptionsDialog(BuildContext context, WordEntry entry) {
    if (_disposed || _isProcessing) return;
    
    // Defensive: verify entry is still in the list
    if (!widget.words.contains(entry)) {
      _showMessage('Word no longer exists');
      return;
    }
    
    final displayWord = entry.word.length > 50 
        ? '${entry.word.substring(0, 50)}...' 
        : entry.word;
    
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
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      displayWord,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(height: 1, color: AppColors.cardOutline),
                  const SizedBox(height: 8),
                  ActionRow(
                    label: 'Edit',
                    color: AppColors.primaryText,
                    onTap: () {
                      Navigator.pop(ctx);
                      _editWordDialog(entry);
                    },
                  ),
                  const SizedBox(height: 4),
                  ActionRow(
                    label: 'Delete',
                    color: AppColors.red,
                    onTap: () {
                      Navigator.pop(ctx);
                      _deleteWordDialog(entry);
                    },
                  ),
                  const SizedBox(height: 4),
                  ActionRow(
                    label: 'Cancel',
                    color: AppColors.secondaryText,
                    onTap: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _editWordDialog(WordEntry entry) async {
    if (_disposed || _isProcessing) return;
    
    // Defensive: verify entry is still in the list
    if (!widget.words.contains(entry)) {
      _showMessage('Word no longer exists');
      return;
    }
    
    _isProcessing = true;
    final controller = TextEditingController(text: entry.word);
    
    try {
      final result = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (ctx) {
          String? errorText;
          bool hasError = false;
          return StatefulBuilder(
            builder: (ctx, setStateDialog) {
              final viewInsets = MediaQuery.viewInsetsOf(ctx);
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
                                'Edit Word',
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
                            CupertinoTextField(
                              controller: controller,
                              autofocus: true,
                              maxLines: 1,
                              maxLength: 500, // Limit word length
                              textInputAction: TextInputAction.done,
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
                            magnifierConfiguration:
                                TextMagnifierConfiguration.disabled,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: hasError
                                    ? AppColors.dimRed
                                    : AppColors.cardOutline,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                          if (errorText != null) ...[
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                errorText ?? '',
                                style: const TextStyle(
                                  color: AppColors.dimRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                          ] else
                            const SizedBox(height: 6),
                          const SizedBox(height: 6),
                          ActionRow(
                            label: 'Save',
                            color: AppColors.primaryText,
                            onTap: () {
                              final raw = controller.text.trim();
                              if (raw.isEmpty) {
                                setStateDialog(() {
                                  hasError = true;
                                  errorText = 'Enter a word';
                                });
                                return;
                              }

                              final parts = raw
                                  .split(RegExp(r'\s+'))
                                  .where((s) => s.isNotEmpty)
                                  .toList();

                              if (parts.length > 1) {
                                setStateDialog(() {
                                  hasError = true;
                                  errorText = 'Multiple words detected';
                                });
                                return;
                              }

                              final newWord = parts.first.toLowerCase();

                              final existing = widget.words
                                  .where((w) => w != entry)
                                  .map((w) => w.word.toLowerCase())
                                  .toSet();

                              if (existing.contains(newWord)) {
                                setStateDialog(() {
                                  hasError = true;
                                  errorText = 'That word already exists';
                                });
                                return;
                              }

                              Navigator.pop(ctx, true);
                            },
                          ),
                          const SizedBox(height: 4),
                          ActionRow(
                            label: 'Cancel',
                            color: AppColors.secondaryText,
                            onTap: () => Navigator.pop(ctx, false),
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
      },
    );

      if (result == true && !_disposed) {
        // Verify entry still exists before modifying
        if (widget.words.contains(entry)) {
          final newWord = controller.text.trim().toLowerCase();
          _safeSetState(() => entry.word = newWord);
          widget.onEdit();
        }
      }
      
      controller.dispose();
    } catch (e) {
      if (kDebugMode) debugPrint('_editWordDialog error: $e');
      controller.dispose();
    } finally {
      _isProcessing = false;
    }
  }

  void _deleteWordDialog(WordEntry entry) async {
    if (_disposed || _isProcessing) return;
    
    // Defensive: verify entry is still in the list
    if (!widget.words.contains(entry)) {
      _showMessage('Word no longer exists');
      return;
    }
    
    _isProcessing = true;
    
    try {
      final confirm = await showCupertinoModalPopup<bool>(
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
                        'Delete Word',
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
                      label: 'Cancel',
                      color: AppColors.secondaryText,
                      onTap: () => Navigator.pop(ctx, false),
                    ),
                    const SizedBox(height: 4),
                    ActionRow(
                      label: 'Delete',
                      color: AppColors.red,
                      onTap: () => Navigator.pop(ctx, true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      if (confirm == true && !_disposed) {
        // Verify entry still exists before removing
        if (widget.words.contains(entry)) {
          _safeSetState(() => widget.words.remove(entry));
          widget.onEdit();
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_deleteWordDialog error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  /// Shows a message dialog with safety checks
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
}

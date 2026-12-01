import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_service.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/vault_provider.dart';

class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _searchController = TextEditingController();

  final List<String> _suggestedQueries = [
    "Educational certificates and test papers",
    "Coding questions and exam assignments",
    "Find my recent payment documents",
    "Show high sensitivity identity files",
    "Documents from this month",
    "Tax returns and financial invoices",
    "Aadhaar and PAN card records",
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _executeSearch(String query) {
    if (query.trim().isNotEmpty) {
      _searchController.text = query;
      context.read<VaultProvider>().search(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vault = context.watch<VaultProvider>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header matching Fig 1(b) / 2(b)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: VaultTheme.primaryCyan.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.psychology_outlined, color: VaultTheme.primaryCyan, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "SEMANTIC DISCOVERY",
                        style: TextStyle(
                          color: VaultTheme.primaryCyan,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        "Ask your vault",
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Search by meaning, not only keywords.",
                style: TextStyle(color: VaultTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 20),

              // Search Bar with neon action button (Matching Fig 1(b))
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: _executeSearch,
                      decoration: InputDecoration(
                        hintText: "Find my recent payment documents...",
                        hintStyle: const TextStyle(color: VaultTheme.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search, color: VaultTheme.textMuted),
                        filled: true,
                        fillColor: VaultTheme.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: VaultTheme.surfaceBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: VaultTheme.surfaceBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: VaultTheme.primaryCyan),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: VaultTheme.primaryCyan,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_forward, color: Colors.black),
                      onPressed: () => _executeSearch(_searchController.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Suggested queries / Prompt chips (Matching Fig 1(b))
              if (vault.searchResults.isEmpty && !vault.isSearching) ...[
                const Text(
                  "Recent / Suggested queries",
                  style: TextStyle(color: VaultTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _suggestedQueries.map((q) {
                    return InkWell(
                      onTap: () => _executeSearch(q),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: VaultTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: VaultTheme.surfaceBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.history, size: 14, color: VaultTheme.textMuted),
                            const SizedBox(width: 8),
                            Text(
                              q,
                              style: const TextStyle(fontSize: 12, color: VaultTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              // Search Results
              if (vault.isSearching)
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: VaultTheme.primaryCyan),
                        SizedBox(height: 16),
                        Text(
                          "Encoding query & calculating FAISS vector cosine similarities...",
                          style: TextStyle(color: VaultTheme.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              else if (vault.searchResults.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Semantic Matches (${vault.searchResults.length})",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        vault.clearSearch();
                      },
                      child: const Text("Clear", style: TextStyle(color: VaultTheme.textMuted, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    itemCount: vault.searchResults.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = vault.searchResults[index];
                      return _buildResultCard(item, vault);
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(SearchResult item, VaultProvider vault) {
    final matchPercentage = (item.score * 100).toInt().clamp(10, 99);
    final isHighScore = matchPercentage >= 75;

    Color categoryColor = VaultTheme.primaryCyan;
    IconData categoryIcon = Icons.description_outlined;
    switch (item.category.toLowerCase()) {
      case 'educational':
        categoryColor = VaultTheme.primaryCyan;
        categoryIcon = Icons.school_outlined;
        break;
      case 'identity':
        categoryColor = Colors.purpleAccent;
        categoryIcon = Icons.badge_outlined;
        break;
      case 'financial':
        categoryColor = VaultTheme.accentNeon;
        categoryIcon = Icons.account_balance_wallet_outlined;
        break;
      case 'medical':
        categoryColor = Colors.amberAccent;
        categoryIcon = Icons.local_hospital_outlined;
        break;
    }

    return InkWell(
      onTap: () => _showSearchResultDetails(item, vault),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VaultTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isHighScore ? categoryColor.withValues(alpha: 0.35) : VaultTheme.surfaceBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(categoryIcon, size: 18, color: categoryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.originalName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: VaultTheme.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${item.category} • ${item.sensitivity} Sensitivity",
                        style: const TextStyle(color: VaultTheme.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isHighScore
                        ? VaultTheme.primaryCyan.withValues(alpha: 0.15)
                        : VaultTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isHighScore
                          ? VaultTheme.primaryCyan.withValues(alpha: 0.4)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    "$matchPercentage% Match",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isHighScore ? VaultTheme.primaryCyan : VaultTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (item.snippet != null && item.snippet!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: VaultTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: VaultTheme.surfaceBorder.withValues(alpha: 0.5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.auto_awesome, size: 13, color: VaultTheme.primaryCyan),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.snippet!,
                        style: const TextStyle(fontSize: 11, color: VaultTheme.textSecondary),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Tap to view decrypted document details",
                  style: TextStyle(color: VaultTheme.textMuted, fontSize: 11),
                ),
                Icon(Icons.chevron_right, size: 16, color: VaultTheme.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showSearchResultDetails(SearchResult item, VaultProvider vault) {
    VaultDocument? doc;
    for (final d in vault.documents) {
      if (d.id == item.docId) {
        doc = d;
        break;
      }
    }

    doc ??= VaultDocument(
      id: item.docId,
      userId: '',
      originalName: item.originalName,
      fileSize: 0,
      mimeType: 'application/octet-stream',
      category: item.category,
      sensitivity: item.sensitivity,
      contentHash: '',
      piiSummary: {},
      summaryPreview: item.snippet,
      createdAt: DateTime.now(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        bool isDecrypting = false;
        final targetDoc = doc!;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: VaultTheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.psychology, color: VaultTheme.primaryCyan),
                        const SizedBox(width: 8),
                        const Text(
                          "SEMANTIC MATCH DETAILS",
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: VaultTheme.primaryCyan, letterSpacing: 1.2),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: VaultTheme.textMuted),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      targetDoc.originalName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: VaultTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        Chip(
                          backgroundColor: VaultTheme.surfaceElevated,
                          label: Text("${(item.score * 100).toInt()}% Match Confidence", style: const TextStyle(color: VaultTheme.primaryCyan, fontSize: 11, fontWeight: FontWeight.bold)),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          backgroundColor: VaultTheme.surfaceElevated,
                          label: Text(targetDoc.category, style: const TextStyle(color: VaultTheme.textSecondary, fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        ),
                        Chip(
                          backgroundColor: targetDoc.sensitivity == "HIGH" ? VaultTheme.statusDanger.withValues(alpha: 0.15) : VaultTheme.surfaceElevated,
                          label: Text(
                            "${targetDoc.sensitivity} Sensitivity",
                            style: TextStyle(
                              color: targetDoc.sensitivity == "HIGH" ? VaultTheme.statusDanger : VaultTheme.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (item.snippet != null && item.snippet!.isNotEmpty) ...[
                      const Text("Semantic Analysis & Relevance:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: VaultTheme.textMuted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VaultTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: VaultTheme.primaryCyan.withValues(alpha: 0.2)),
                        ),
                        child: Text(
                          item.snippet!,
                          style: const TextStyle(fontSize: 12, color: VaultTheme.textPrimary, height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (targetDoc.summaryPreview != null && targetDoc.summaryPreview!.isNotEmpty) ...[
                      const Text("Document Content Preview:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: VaultTheme.textMuted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VaultTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          targetDoc.summaryPreview!,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: VaultTheme.textSecondary, height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    ElevatedButton.icon(
                      onPressed: isDecrypting
                          ? null
                          : () async {
                              setModalState(() => isDecrypting = true);
                              try {
                                final res = await ApiService().downloadAndDecryptDocument(targetDoc);
                                if (!modalCtx.mounted) return;
                                Navigator.pop(modalCtx);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Decrypted and saved: ${res['filename']}"),
                                    backgroundColor: VaultTheme.statusSafe,
                                  ),
                                );
                              } catch (e) {
                                if (modalCtx.mounted) setModalState(() => isDecrypting = false);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text("Decryption failed: $e"),
                                    backgroundColor: VaultTheme.statusDanger,
                                  ),
                                );
                              } finally {
                                if (modalCtx.mounted) setModalState(() => isDecrypting = false);
                              }
                            },
                      icon: isDecrypting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                          : const Icon(Icons.lock_open, color: Colors.black),
                      label: Text(isDecrypting ? "DECRYPTING HARDWARE KEY..." : "DECRYPT & DOWNLOAD", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VaultTheme.accentNeon,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

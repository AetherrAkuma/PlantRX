import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import 'history_detail_screen.dart';

class FarmHistoryScreen extends StatefulWidget {
  const FarmHistoryScreen({super.key});

  @override
  State<FarmHistoryScreen> createState() => _FarmHistoryScreenState();
}

class _FarmHistoryScreenState extends State<FarmHistoryScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic>? _history;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    final auth = context.read<AuthProvider>();
    if (auth.userId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final data = await _apiService.getUserHistory(auth.userId!);
      setState(() {
        _history = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error fetching history: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: const Text("My Farm Ledger"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1B5E20),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
        : (_history == null || _history!.isEmpty)
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: _fetchHistory,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                itemCount: _history!.length,
                itemBuilder: (context, index) {
                  final entry = _history![index];
                  return _buildHistoryCard(entry);
                },
              ),
            ),
    );
  }

  // ── Edit entry dialog ───────────────────────────────────────────

  void _showEditDialog(Map<String, dynamic> entry) {
    double editAmount = 0;
    File? editImage;
    final editNotesController = TextEditingController(text: entry['notes'] ?? '');
    if (entry['amount_used'] != null) {
      final match = RegExp(r'(\d+)').firstMatch(entry['amount_used']);
      if (match != null) editAmount = double.parse(match.group(1)!);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Documentation", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text("Amount Used (ml)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
              Row(
                children: [
                  Expanded(child: Slider(value: editAmount, min: 0, max: 500, divisions: 100, activeColor: const Color(0xFF2E7D32), label: "${editAmount.round()} ml", onChanged: (v) => setModalState(() => editAmount = v))),
                  SizedBox(width: 70, child: Text("${editAmount.round()} ml", style: const TextStyle(fontWeight: FontWeight.bold))),
                ],
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picker = ImagePicker();
                  final source = (Platform.isWindows || Platform.isLinux || Platform.isMacOS) ? ImageSource.gallery : ImageSource.camera;
                  final img = await picker.pickImage(source: source);
                  if (img != null) setModalState(() => editImage = File(img.path));
                },
                child: Container(
                  height: 80, width: double.infinity,
                  decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[300]!)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(editImage != null ? Icons.check_circle : Icons.add_a_photo_rounded, color: editImage != null ? Colors.green : Colors.grey),
                    const SizedBox(width: 8),
                    Text(editImage != null ? "Photo Added" : "Add Documentation Photo", style: TextStyle(color: editImage != null ? Colors.green : Colors.grey)),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: editNotesController,
                maxLines: 3,
                decoration: const InputDecoration(hintText: "Diary notes", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await _apiService.updateHistoryEntry(
                        historyId: entry['id'],
                        amountUsed: editAmount > 0 ? "${editAmount.round()} ml" : null,
                        notes: editNotesController.text.isNotEmpty ? editNotesController.text : null,
                        imagePath: editImage?.path,
                      );
                      Navigator.pop(ctx);
                      _fetchHistory();
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Entry updated!"), backgroundColor: Colors.green));
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Update failed: $e"), backgroundColor: Colors.red));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text("SAVE CHANGES", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_edu_rounded, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 24),
          const Text("No prescriptions saved yet.", style: TextStyle(color: Colors.grey, fontSize: 18)),
          const SizedBox(height: 8),
          const Text("Save your first diagnosis to start your ledger.", style: TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(dynamic entry) {
    final String? imageUrl = entry['image_path'] != null 
        ? "${ApiService.baseUrl}/${entry['image_path']}" 
        : null;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => HistoryDetailScreen(entry: entry)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl != null)
                Image.network(
                  imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: const Color(0xFF2E7D32).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Text(entry['crop_name'].toString().toUpperCase(), style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold, fontSize: 10)),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(_formatDate(entry['applied_at']), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(entry['disease_name'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_rounded, color: Color(0xFF2E7D32)),
                          tooltip: "Add documentation",
                          onPressed: () => _showEditDialog(entry),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.science_rounded, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text("Rx: ${entry['active_ingredient']}", style: const TextStyle(color: Colors.grey, fontSize: 14)),
                      ],
                    ),
                    if (entry['amount_used'] != null && entry['amount_used'].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.opacity_rounded, size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text("Amount: ${entry['amount_used']}", style: const TextStyle(color: Colors.grey, fontSize: 14)),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showEditDialog(entry),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey[300]!)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.opacity_rounded, size: 14, color: Colors.grey),
                            SizedBox(width: 4),
                            Text("Add amount used", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ]),
                        ),
                      ),
                    ],
                    if (imageUrl == null) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showEditDialog(entry),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey[300]!)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.add_a_photo_rounded, size: 14, color: Colors.grey),
                            SizedBox(width: 4),
                            Text("Add photo", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ]),
                        ),
                      ),
                    ],
                    if (entry['notes'] != null && entry['notes'].toString().isNotEmpty) ...[
                      const Divider(height: 24),
                      Row(
                        children: [
                          const Text("DIARY NOTES", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.1)),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => _showEditDialog(entry),
                            child: const Icon(Icons.edit_rounded, size: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(entry['notes'], style: const TextStyle(fontSize: 14, color: Colors.black87, fontStyle: FontStyle.italic)),
                    ] else ...[
                      const Divider(height: 24),
                      GestureDetector(
                        onTap: () => _showEditDialog(entry),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey[200]!)),
                          child: const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.note_add_rounded, size: 14, color: Colors.grey),
                            SizedBox(width: 4),
                            Text("Add notes", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ]),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return "${date.day}/${date.month}/${date.year}";
    } catch (e) {
      return dateStr;
    }
  }
}

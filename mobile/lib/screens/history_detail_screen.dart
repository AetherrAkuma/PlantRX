import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class HistoryDetailScreen extends StatefulWidget {
  final Map<String, dynamic> entry;

  const HistoryDetailScreen({super.key, required this.entry});

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  final ApiService _apiService = ApiService();
  late Map<String, dynamic> _entry;

  @override
  void initState() {
    super.initState();
    _entry = Map.from(widget.entry);
  }

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = _entry['image_path'] != null 
        ? "${ApiService.baseUrl}/${_entry['image_path']}" 
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: Text(_entry['disease_name'] ?? "History Detail"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1B5E20),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: "Edit documentation",
            onPressed: _showEditDialog,
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: imageUrl != null ? 300 : 120,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(_entry['disease_name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 10, color: Colors.black54)])),
              background: imageUrl != null 
                ? Image.network(imageUrl, fit: BoxFit.cover)
                : Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)]),
                    ),
                  ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMetaInfo(),
                  const SizedBox(height: 32),
                  const Text("PATHOLOGY DESCRIPTION", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                  const SizedBox(height: 12),
                    Text(_entry['disease_description'] ?? "No description available.", style: const TextStyle(fontSize: 16, height: 1.6)),
                  const SizedBox(height: 40),
                  _buildTreatmentSection(),
                    if (_entry['notes'] != null && _entry['notes'].toString().isNotEmpty) ...[
                      const SizedBox(height: 40),
                      const Text("FARMER'S DIARY NOTES", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.green.withOpacity(0.1)),
                        ),
                        child: Text(_entry['notes'], style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic)),
                      ),
                    ],
                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaInfo() {
    return Row(
      children: [
        _metaChip(Icons.eco_rounded, _entry['crop_name']),
        const SizedBox(width: 12),
        _metaChip(Icons.calendar_today_rounded, _formatDate(_entry['applied_at'])),
      ],
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5)]),
      child: Row(
        children: [
          Icon(icon, size: 14, color: const Color(0xFF2E7D32)),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildTreatmentSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.science_rounded, color: Color(0xFF2E7D32)), SizedBox(width: 12), Text("Prescribed Treatment", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
          const Divider(height: 32),
          _detailRow("Active Ingredient", _entry['active_ingredient']),
          _detailRow("Brand Used", _entry['brand_name'] ?? "Generic"),
          _detailRow("Dosage Rate", _entry['dosage_rate']),
          _detailRow("Amount Applied", _entry['amount_used'] ?? "Not recorded"),
          _detailRow("Timing", _entry['application_timing']),
          _detailRow("Frequency", _entry['frequency']),
          const SizedBox(height: 16),
          const Text("Safety Instructions:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          const SizedBox(height: 8),
          Text(_entry['safety_precautions'] ?? "Follow standard safety protocols.", style: const TextStyle(fontSize: 14, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        ],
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

  void _showEditDialog() {
    double editAmount = 0;
    File? editImage;
    final editNotesController = TextEditingController(text: _entry['notes'] ?? '');
    if (_entry['amount_used'] != null) {
      final match = RegExp(r'(\d+)').firstMatch(_entry['amount_used']);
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
              const Text("Edit Application Log", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                    Text(editImage != null ? "Photo Added" : "Change Documentation Photo", style: TextStyle(color: editImage != null ? Colors.green : Colors.grey)),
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
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        try {
                          await _apiService.deleteHistoryEntry(_entry['id']);
                          Navigator.pop(ctx);
                          Navigator.pop(context);
                        } catch (e) {
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e"), backgroundColor: Colors.red));
                        }
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                      child: const Text("DELETE"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          await _apiService.updateHistoryEntry(
                            historyId: _entry['id'],
                            amountUsed: editAmount > 0 ? "${editAmount.round()} ml" : null,
                            notes: editNotesController.text.isNotEmpty ? editNotesController.text : null,
                            imagePath: editImage?.path,
                          );
                          setState(() {
                            _entry['amount_used'] = editAmount > 0 ? "${editAmount.round()} ml" : null;
                            _entry['notes'] = editNotesController.text.isNotEmpty ? editNotesController.text : null;
                            if (editImage != null) _entry['image_path'] = "updated";
                          });
                          Navigator.pop(ctx);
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
            ],
          ),
        ),
      ),
    );
  }
}

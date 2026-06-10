import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../services/pdf_service.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';
import 'auth_screen.dart';

class DiagnosisResultScreen extends StatefulWidget {
  final Map<String, dynamic> result;
  final String cropName;
  final int cropId;

  const DiagnosisResultScreen({
    super.key,
    required this.result,
    required this.cropName,
    required this.cropId,
  });

  @override
  State<DiagnosisResultScreen> createState() => _DiagnosisResultScreenState();
}

class _DiagnosisResultScreenState extends State<DiagnosisResultScreen> {
  final ApiService _apiService = ApiService();
  bool _isSaving = false;
  File? _selectedImage;
  final _notesController = TextEditingController();
  double _amountValue = 0.0;
  final _amountController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: const Text("Diagnosis Report"),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B5E20),
        actions: [
          IconButton(
            onPressed: () => PdfService.generatePrescription(widget.result, widget.cropName),
            icon: const Icon(Icons.share_rounded),
            tooltip: "Share Report",
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 32),
                  const Text("IDENTIFIED PATHOLOGY", style: TextStyle(color: Colors.grey, letterSpacing: 1.2, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(widget.result['disease'], style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0xFF2E7D32).withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                        child: Text("${widget.result['confidence_score']}% Match", style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(widget.result['description'], style: const TextStyle(fontSize: 16, color: Colors.black87, height: 1.6)),
                  const SizedBox(height: 40),
                  _buildTreatmentSection(),
                  const SizedBox(height: 32),
                  _buildExplanationSection(),
                  const SizedBox(height: 32),
                  _buildDiaryPreview(),
                ],
              ),
            ),
          ),
          _buildBottomAction(context),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
            child: const Text("Rx", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.cropName, style: const TextStyle(color: Colors.white70, fontSize: 14)),
              Text(widget.result['confidence_score'] > 85 ? "High Confidence" : "Hybrid Analysis Result", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTreatmentSection() {
    final t = widget.result['treatment'];
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.science_rounded, color: Color(0xFF2E7D32)), SizedBox(width: 12), Text("Clinical Treatment", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
          const Divider(height: 32),
          _detailRow("Active Chemical", t['active_ingredient']),
          _detailRow("Commercial Brand", t['brand_name']),
          _detailRow("Dosage Rate", t['dosage_rate']),
          _detailRow("Application Timing", t['application_timing']),
          _detailRow("Spray Frequency", t['frequency']),
          const SizedBox(height: 16),
          const Text("Safety & Compliance:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          const SizedBox(height: 8),
          Text(t['safety_precautions'] ?? 'Always follow product label instructions. Wear appropriate PPE.', style: const TextStyle(fontSize: 14, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildExplanationSection() {
    final expl = widget.result['explanation'];
    if (expl == null) return const SizedBox.shrink();

    final matched = (expl['matched_keywords'] as List?) ?? [];
    final alternatives = (expl['alternative_diseases'] as List?) ?? [];
    final indicators = (expl['key_indicators'] as List?) ?? [];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.insights_rounded, color: Color(0xFF1565C0)),
              SizedBox(width: 12),
              Text("How This Diagnosis Was Made", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 24),

          Text(expl['how_it_matched'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5)),
          const SizedBox(height: 16),

          if (matched.isNotEmpty) ...[
            const Text("Matched Keywords", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0), fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: matched.map<Widget>((kw) => Chip(
                label: Text(kw.toString(), style: const TextStyle(fontSize: 12)),
                backgroundColor: const Color(0xFF1565C0).withOpacity(0.1),
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
              )).toList(),
            ),
            const SizedBox(height: 16),
          ],

          if (indicators.isNotEmpty) ...[
            const Text("Key Indicators from Disease Profile", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0), fontSize: 13)),
            const SizedBox(height: 8),
            ...indicators.map<Widget>((ind) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("  •  ", style: TextStyle(color: Color(0xFF1565C0))),
                Expanded(child: Text(ind.toString(), style: const TextStyle(fontSize: 13, color: Colors.black87))),
              ]),
            )),
            const SizedBox(height: 16),
          ],

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Confidence Calculation", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 6),
                Text(expl['confidence_breakdown'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.5)),
              ],
            ),
          ),

          if (alternatives.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text("Other Possible Matches", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0), fontSize: 13)),
            const SizedBox(height: 8),
            ...alternatives.map<Widget>((alt) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(child: Text(alt['name'] ?? '', style: const TextStyle(fontSize: 13))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text("${(alt['confidence_score'] ?? 0).toString()}%", style: const TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String? value) {
    final v = value ?? 'N/A';
    return Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))]));
  }

  Widget _buildDiaryPreview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(border: Border.all(color: Colors.grey[300]!, style: BorderStyle.solid), borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [Icon(Icons.history_rounded, color: Color(0xFF2E7D32)), SizedBox(width: 8), Text("Application Log", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))]),
          const Divider(height: 24),
          if (_selectedImage != null) ...[
            ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(_selectedImage!, height: 150, width: double.infinity, fit: BoxFit.cover)),
            const SizedBox(height: 12),
          ],
          GestureDetector(
            onTap: _pickDocumentationImage,
            child: Container(
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[300]!)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(_selectedImage != null ? Icons.check_circle : Icons.add_a_photo_rounded, color: _selectedImage != null ? Colors.green : Colors.grey),
                const SizedBox(width: 8),
                Text(_selectedImage != null ? "Documentation Photo Added" : "Add Documentation Photo", style: TextStyle(color: _selectedImage != null ? Colors.green : Colors.grey)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          const Text("Amount Used (ml/L)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _amountValue,
                  min: 0,
                  max: 500,
                  divisions: 100,
                  activeColor: const Color(0xFF2E7D32),
                  label: "${_amountValue.round()} ml",
                  onChanged: (v) => setState(() => _amountValue = v),
                ),
              ),
              SizedBox(
                width: 70,
                child: Text("${_amountValue.round()} ml", style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.note_add_rounded, color: Colors.grey, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(_notesController.text.isEmpty ? "Tap to add diary notes" : _notesController.text, style: const TextStyle(color: Colors.grey, fontSize: 13))),
              IconButton(onPressed: _showNotesDialog, icon: const Icon(Icons.edit_rounded, color: Color(0xFF2E7D32), size: 20)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickDocumentationImage() async {
    final picker = ImagePicker();
    final source = (Platform.isWindows || Platform.isLinux || Platform.isMacOS) ? ImageSource.gallery : ImageSource.camera;
    final img = await picker.pickImage(source: source);
    if (img != null) {
      setState(() => _selectedImage = File(img.path));
    }
  }

  void _showNotesDialog() {
    final editController = TextEditingController(text: _notesController.text);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Diary Notes"),
        content: TextField(
          controller: editController,
          maxLines: 4,
          decoration: const InputDecoration(hintText: "e.g. Applied 50% concentration at 9am", border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(onPressed: () { setState(() => _notesController.text = editController.text); Navigator.pop(context); }, child: const Text("Save")),
        ],
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : (auth.isAuthenticated ? _handleSaveToHistory : () => _showAuthPrompt(context)),
                icon: const Icon(Icons.save_rounded),
                label: Text(_isSaving ? "SAVING..." : "SAVE TO FARM HISTORY", style: const TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () => PdfService.generatePrescription(widget.result, widget.cropName),
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: const Text("EXPORT PDF"),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red[800], side: BorderSide(color: Colors.red[800]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 56,
                width: 56,
                child: OutlinedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Icon(Icons.home_rounded, color: Colors.green)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAuthPrompt(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Sign in Required"),
        content: const Text("Create an account or sign in to save prescriptions to your farm ledger."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AuthScreen()));
            },
            child: const Text("Sign In"),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSaveToHistory() async {
    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();
    
    try {
      await _apiService.logHistory(
        userId: auth.userId!,
        cropId: widget.cropId,
        treatmentId: widget.result['treatment']?['id'] ?? 0,
        amountUsed: _amountValue > 0 ? "${_amountValue.round()} ml" : null,
        notes: _notesController.text,
        imagePath: _selectedImage?.path,
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Prescription saved to your farm ledger!"), backgroundColor: Colors.green));
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error saving: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/diagnosis_provider.dart';
import '../services/pdf_service.dart';
import 'analysis_screen.dart';
import 'diagnosis_result_screen.dart';
import '../widgets/error_window.dart';

class SymptomInputScreen extends StatefulWidget {
  final int cropId;
  final String cropName;

  const SymptomInputScreen({super.key, required this.cropId, required this.cropName});

  @override
  State<SymptomInputScreen> createState() => _SymptomInputScreenState();
}

class _SymptomInputScreenState extends State<SymptomInputScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _selectedSymptoms = [];

  final List<String> _presets = [
    "Yellow Leaves",
    "Wilting",
    "Brown Spots",
    "Diamond Lesions",
    "Stunted Growth",
    "Holes in Leaves",
    "White Fuzz",
    "Root Rot"
  ];

  void _toggleSymptom(String symptom) {
    setState(() {
      if (_selectedSymptoms.contains(symptom)) {
        _selectedSymptoms.remove(symptom);
      } else {
        _selectedSymptoms.add(symptom);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiagnosisProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: Text("${widget.cropName} Analysis"),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B5E20),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Step 2: Observations",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.blue[100]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Tip: The more detailed your description, the more accurate the AI diagnosis will be.",
                      style: TextStyle(fontSize: 13, color: Colors.blue),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            // Preset Chips
            const Text(
              "Common Symptoms",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B5E20)),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _presets.map((s) {
                final isSelected = _selectedSymptoms.contains(s);
                return FilterChip(
                  label: Text(s),
                  selected: isSelected,
                  onSelected: (_) => _toggleSymptom(s),
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFF2E7D32).withOpacity(0.15),
                  checkmarkColor: const Color(0xFF2E7D32),
                  labelStyle: TextStyle(
                    color: isSelected ? const Color(0xFF1B5E20) : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? const Color(0xFF2E7D32) : Colors.grey[300]!,
                    ),
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 32),
            const Text(
              "Other Observations",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1B5E20)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "e.g., Small diamond-shaped spots with grey centers...",
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(20),
              ),
            ),
            
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                onPressed: provider.isLoading ? null : () async {
                  String combinedText = _selectedSymptoms.join(", ") + " " + _controller.text;
                  if (combinedText.trim().isEmpty) {
                    _showToast(context, "Please provide at least one symptom.");
                    return;
                  }
                  
                  await provider.performDiagnosis(widget.cropId, combinedText);
                  
                  if (provider.error != null) {
                    ErrorWindow.show(
                      context,
                      message: provider.error!,
                      type: provider.error!.contains("not match") ? ErrorType.noPathology : ErrorType.connection,
                    );
                  } else if (provider.lastResult != null) {
                    // Navigate to Analysis Screen first
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AnalysisScreen(
                          symptoms: combinedText,
                          onComplete: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DiagnosisResultScreen(
                                  result: provider.lastResult!,
                                  cropName: widget.cropName,
                                  cropId: widget.cropId,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: provider.isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("ANALYZE NOW", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // _showResultDialog removed in favor of DiagnosisResultScreen

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }
}

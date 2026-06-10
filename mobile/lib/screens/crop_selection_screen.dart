import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/diagnosis_provider.dart';
import 'symptom_input_screen.dart';
import '../widgets/error_window.dart';

class CropSelectionScreen extends StatefulWidget {
  const CropSelectionScreen({super.key});

  @override
  State<CropSelectionScreen> createState() => _CropSelectionScreenState();
}

class _CropSelectionScreenState extends State<CropSelectionScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<DiagnosisProvider>().fetchCrops());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DiagnosisProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: const Text("Select Your Crop"),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF1B5E20),
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)))
          : provider.error != null
              ? _buildErrorState(provider)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Text(
                        "Step 1: Identification",
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        itemCount: provider.crops.length,
                        itemBuilder: (context, index) {
                          final crop = provider.crops[index];
                          return _buildCropCard(context, crop);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildCropCard(BuildContext context, dynamic crop) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.eco_rounded, color: Color(0xFF2E7D32)),
          ),
          title: Text(
            crop['name'],
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          subtitle: const Text("Tap to identify symptoms"),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SymptomInputScreen(
                  cropId: crop['id'],
                  cropName: crop['name'],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildErrorState(DiagnosisProvider provider) {
    final bool isMaintenance = provider.error!.contains("MAINTENANCE");
    
    // Automatically show the specialized ErrorWindow if it's a maintenance event
    if (isMaintenance) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ErrorWindow.show(
          context,
          message: provider.error!.replaceAll("MAINTENANCE: ", ""),
          type: ErrorType.maintenance,
          onRetry: () => provider.fetchCrops(),
        );
      });
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (isMaintenance ? Colors.amber : Colors.red).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isMaintenance ? Icons.construction_rounded : Icons.cloud_off_rounded,
                size: 64,
                color: isMaintenance ? Colors.amber[800] : Colors.red[700],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isMaintenance ? "System Maintenance" : "Connection Failed",
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              isMaintenance 
                ? "The diagnostic engine is being upgraded. Please check back shortly."
                : "We couldn't reach the PlantRx servers. Please check your internet connection.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 200,
              height: 50,
              child: ElevatedButton(
                onPressed: () => provider.fetchCrops(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isMaintenance ? Colors.amber[800] : const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("TRY AGAIN", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1)),
              ),
            ),
            if (!isMaintenance)
              TextButton(
                onPressed: () => ErrorWindow.show(
                  context,
                  message: provider.error!,
                  type: ErrorType.connection,
                  onRetry: () => provider.fetchCrops(),
                ),
                child: const Text("View Technical Details", style: TextStyle(color: Colors.grey)),
              ),
          ],
        ),
      ),
    );
  }
}

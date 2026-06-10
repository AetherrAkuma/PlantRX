import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:async';

class AnalysisScreen extends StatefulWidget {
  final String symptoms;
  final VoidCallback onComplete;

  const AnalysisScreen({super.key, required this.symptoms, required this.onComplete});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  double _progress = 0;
  String _currentStep = "Initializing AI Engine...";
  Timer? _timer;
  final List<String> _steps = [
    "Tokenizing symptom description...",
    "Extracting 384-dimensional vector embeddings...",
    "Querying FAISS hybrid index...",
    "Calculating semantic similarity...",
    "Verifying biological crop constraints...",
    "Finalizing diagnostic report...",
  ];

  @override
  void initState() {
    super.initState();
    _startAnalysis();
  }

  void _startAnalysis() {
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      setState(() {
        _progress += 0.015;
        
        int stepIndex = (_progress * _steps.length).toInt();
        if (stepIndex < _steps.length) {
          _currentStep = _steps[stepIndex];
        }

        if (_progress >= 1.0) {
          _progress = 1.0;
          timer.cancel();
          Future.delayed(const Duration(milliseconds: 800), widget.onComplete);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF001A00), // Dark green for "High Tech" feel
      body: Stack(
        children: [
          // Background Matrix/Grid Effect (Simplified)
          Positioned.fill(
            child: Opacity(
              opacity: 0.1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 10),
                itemBuilder: (context, index) => Container(
                  decoration: BoxDecoration(border: Border.all(color: Colors.green, width: 0.1)),
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  const SizedBox(height: 40),
                  const Icon(Icons.psychology_rounded, size: 64, color: Colors.greenAccent),
                  const SizedBox(height: 24),
                  const Text(
                    "AI SEMANTIC ANALYSIS",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.greenAccent, 
                      fontSize: 20, 
                      fontWeight: FontWeight.bold, 
                      letterSpacing: 4
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Analyzing: \"${widget.symptoms.length > 40 ? '${widget.symptoms.substring(0, 37)}...' : widget.symptoms}\"",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white54, fontSize: 13, fontStyle: FontStyle.italic),
                  ),
                  const SizedBox(height: 64),
                  
                  // Animated Graph Visual
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: 1.0,
                        barGroups: List.generate(6, (i) => _makeGroup(i, _getAnimatedValue(i))),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 64),
                  
                  // Progress Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.greenAccent.withOpacity(0.2)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _currentStep,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                            ),
                            Text(
                              "${(_progress * 100).toInt()}%",
                              style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: _progress,
                          backgroundColor: Colors.white10,
                          color: Colors.greenAccent,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  const Text(
                    "DO NOT CLOSE THE APPLICATION",
                    style: TextStyle(color: Colors.white24, fontSize: 10, letterSpacing: 2),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _getAnimatedValue(int i) {
    // Creates a staggered growth effect for the bars
    double val = (_progress * 1.5) - (i * 0.1);
    return val.clamp(0.05, 0.95);
  }

  BarChartGroupData _makeGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: Colors.greenAccent.withOpacity(0.6),
          width: 24,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 1.0,
            color: Colors.white.withOpacity(0.05),
          ),
        ),
      ],
    );
  }
}

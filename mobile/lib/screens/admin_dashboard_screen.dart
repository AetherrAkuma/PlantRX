import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _status;
  List<dynamic>? _users;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final auth = context.read<AuthProvider>();
    try {
      final status = await _apiService.getSystemStatus(auth.token!);
      final users = await _apiService.getUsers(auth.token!);
      setState(() {
        _status = status;
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Admin Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: const Text("System Administration"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _buildStatusCard(auth),
                  const SizedBox(height: 32),
                  const Text("USER MANAGEMENT", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 16),
                  ...(_users?.map((u) => _buildUserTile(u)) ?? []),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusCard(AuthProvider auth) {
    bool isMaint = _status?['maintenance_mode'] ?? false;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("System Health", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("All services operational", style: TextStyle(color: Colors.green, fontSize: 12)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(12)),
                child: const Text("ONLINE", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
          const Divider(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.construction_rounded, color: Colors.orange),
                  SizedBox(width: 12),
                  Text("Maintenance Mode", style: TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              Switch(
                value: isMaint,
                onChanged: (val) async {
                  await _apiService.toggleMaintenance(auth.token!, val);
                  _fetchData();
                },
                activeColor: Colors.orange,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statusItem("${_status?['total_crops']}", "Crops"),
              _statusItem("${_status?['total_diseases']}", "Diseases"),
              _statusItem("${_users?.length}", "Farmers"),
            ],
          )
        ],
      ),
    );
  }

  Widget _statusItem(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  Widget _buildUserTile(dynamic user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: user['role'] == 'admin' ? Colors.blue[50] : Colors.green[50],
          child: Icon(
            user['role'] == 'admin' ? Icons.admin_panel_settings : Icons.person,
            color: user['role'] == 'admin' ? Colors.blue : Colors.green,
          ),
        ),
        title: Text(user['full_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(user['email']),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: user['role'] == 'admin' ? Colors.blue[100] : Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            user['role'].toString().toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: user['role'] == 'admin' ? Colors.blue[900] : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }
}

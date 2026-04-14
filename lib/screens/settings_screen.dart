import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../services/liveness_service.dart';
import '../config.dart';

/// Settings screen for configuring API URL and liveness detection.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlController;
  bool _isChecking = false;
  bool? _connectionResult;

  @override
  void initState() {
    super.initState();
    final apiService = context.read<ApiService>();
    _urlController = TextEditingController(text: apiService.baseUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _saveUrl() async {
    final apiService = context.read<ApiService>();
    await apiService.setBaseUrl(_urlController.text.trim());

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Đã lưu URL API'),
        backgroundColor: const Color(0xFF00E676),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _testConnection() async {
    setState(() {
      _isChecking = true;
      _connectionResult = null;
    });

    final apiService = context.read<ApiService>();
    // Save URL first
    await apiService.setBaseUrl(_urlController.text.trim());
    final connected = await apiService.checkConnection();

    if (!mounted) return;

    setState(() {
      _isChecking = false;
      _connectionResult = connected;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Cài đặt',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // API Configuration Section
          _buildSectionHeader('Cấu hình API', Icons.cloud_outlined),
          const SizedBox(height: 12),
          _buildCard(
            children: [
              const Text(
                'API Base URL',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _urlController,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  hintText: AppConfig.defaultApiBaseUrl,
                  hintStyle: TextStyle(color: Colors.white.withAlpha(51)),
                  filled: true,
                  fillColor: const Color(0xFF0D1117),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withAlpha(26),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withAlpha(26),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF448AFF),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saveUrl,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Lưu'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF448AFF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isChecking ? null : _testConnection,
                      icon: _isChecking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF448AFF),
                              ),
                            )
                          : const Icon(Icons.wifi_find_rounded, size: 18),
                      label: Text(_isChecking ? 'Đang kiểm tra...' : 'Kiểm tra'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF448AFF),
                        side: const BorderSide(color: Color(0xFF448AFF)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_connectionResult != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _connectionResult!
                        ? const Color(0xFF00E676).withAlpha(26)
                        : Colors.redAccent.withAlpha(26),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _connectionResult!
                          ? const Color(0xFF00E676).withAlpha(77)
                          : Colors.redAccent.withAlpha(77),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _connectionResult!
                            ? Icons.check_circle_rounded
                            : Icons.error_rounded,
                        color: _connectionResult!
                            ? const Color(0xFF00E676)
                            : Colors.redAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _connectionResult!
                            ? 'Kết nối thành công!'
                            : 'Không thể kết nối đến server',
                        style: TextStyle(
                          color: _connectionResult!
                              ? const Color(0xFF00E676)
                              : Colors.redAccent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),

          // Liveness Detection Section
          _buildSectionHeader('Xác minh khuôn mặt', Icons.face_retouching_natural),
          const SizedBox(height: 12),
          _buildCard(
            children: [
              Consumer<LivenessService>(
                builder: (context, liveness, _) {
                  return Column(
                    children: [
                      _buildToggle(
                        title: 'Liveness Detection',
                        subtitle: 'Yêu cầu chớp mắt và quay đầu để xác minh người thật',
                        value: liveness.enabled,
                        onChanged: (value) {
                          liveness.setEnabled(value);
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 28),

          // About Section
          _buildSectionHeader('Thông tin', Icons.info_outline_rounded),
          const SizedBox(height: 12),
          _buildCard(
            children: [
              _buildInfoRow('Ứng dụng', 'Face Check-in'),
              const Divider(color: Color(0xFF21262D), height: 24),
              _buildInfoRow('Phiên bản', '1.0.0'),
              const Divider(color: Color(0xFF21262D), height: 24),
              _buildInfoRow('ML Kit', 'Google ML Kit Face Detection'),
              const Divider(color: Color(0xFF21262D), height: 24),
              _buildInfoRow('Backend', 'FastAPI + DeepFace + ChromaDB'),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF448AFF), size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withAlpha(13),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildToggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withAlpha(128),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: const Color(0xFF448AFF),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withAlpha(179),
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/api_service.dart';
import '../models/checkin_history.dart';

/// Screen showing check-in history list.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<CheckinHistoryItem> _records = [];
  bool _isLoading = false;
  String? _error;
  final TextEditingController _filterController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory({String? employeeId}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final apiService = context.read<ApiService>();
      final response = await apiService.getHistory(
        limit: 100,
        employeeId: employeeId,
      );

      if (!mounted) return;

      setState(() {
        _records = response.records;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Không thể tải lịch sử: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  String _formatTimestamp(String timestamp) {
    try {
      final dt = DateTime.parse(timestamp);
      return DateFormat('HH:mm:ss - dd/MM/yyyy').format(dt);
    } catch (_) {
      return timestamp;
    }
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
          'Lịch sử Check-in',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _loadHistory(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Tải lại',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withAlpha(26),
                ),
              ),
              child: TextField(
                controller: _filterController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Tìm theo mã nhân viên...',
                  hintStyle: TextStyle(color: Colors.white.withAlpha(77)),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: Colors.white.withAlpha(102),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      Icons.filter_list_rounded,
                      color: Colors.white.withAlpha(102),
                    ),
                    onPressed: () {
                      final text = _filterController.text.trim();
                      _loadHistory(
                        employeeId: text.isEmpty ? null : text,
                      );
                    },
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                onSubmitted: (value) {
                  _loadHistory(
                    employeeId: value.trim().isEmpty ? null : value.trim(),
                  );
                },
              ),
            ),
          ),

          // Count badge
          if (_records.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF448AFF).withAlpha(26),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_records.length} lượt check-in',
                  style: const TextStyle(
                    color: Color(0xFF448AFF),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          // Content
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF448AFF),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 64,
                color: Colors.redAccent.withAlpha(179),
              ),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withAlpha(179),
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadHistory,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Thử lại'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF448AFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 72,
              color: Colors.white.withAlpha(51),
            ),
            const SizedBox(height: 16),
            Text(
              'Chưa có lịch sử check-in',
              style: TextStyle(
                color: Colors.white.withAlpha(128),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hãy check-in để bắt đầu!',
              style: TextStyle(
                color: Colors.white.withAlpha(77),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadHistory(),
      color: const Color(0xFF448AFF),
      backgroundColor: const Color(0xFF161B22),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _records.length,
        itemBuilder: (context, index) {
          return _buildHistoryCard(_records[index], index);
        },
      ),
    );
  }

  Widget _buildHistoryCard(CheckinHistoryItem item, int index) {
    final similarityPercent = (item.similarity * 100).toStringAsFixed(1);
    final isHighSimilarity = item.similarity >= 0.8;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withAlpha(13),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar circle
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF448AFF).withAlpha(179),
                        const Color(0xFF7C4DFF).withAlpha(179),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      item.name.isNotEmpty
                          ? item.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (item.department != null &&
                              item.department!.isNotEmpty) ...[
                            Icon(
                              Icons.business_rounded,
                              size: 14,
                              color: Colors.white.withAlpha(102),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.department!,
                              style: TextStyle(
                                color: Colors.white.withAlpha(128),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: Colors.white.withAlpha(102),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _formatTimestamp(item.timestamp),
                              style: TextStyle(
                                color: Colors.white.withAlpha(102),
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Similarity badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isHighSimilarity
                        ? const Color(0xFF00E676).withAlpha(26)
                        : const Color(0xFFFFA726).withAlpha(26),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isHighSimilarity
                          ? const Color(0xFF00E676).withAlpha(77)
                          : const Color(0xFFFFA726).withAlpha(77),
                    ),
                  ),
                  child: Text(
                    '$similarityPercent%',
                    style: TextStyle(
                      color: isHighSimilarity
                          ? const Color(0xFF00E676)
                          : const Color(0xFFFFA726),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

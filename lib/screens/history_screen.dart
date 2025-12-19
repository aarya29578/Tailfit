import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../widgets/custom_card.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final historyItems = _getMockHistory();

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: historyItems.isEmpty
            ? _buildEmptyState()
            : ListView.builder(
                padding: const EdgeInsets.all(AppConstants.spacingL),
                itemCount: historyItems.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppConstants.spacingL,
                    ),
                    child: _HistoryCard(item: historyItems[index]),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppTheme.secondaryCoolMint.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.history,
              size: 60,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(height: AppConstants.spacingXL),
          Text(
            'No History Yet',
            style: AppTheme.h2,
          ),
          const SizedBox(height: AppConstants.spacingS),
          Text(
            'Your measurement history will appear here',
            style: AppTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<HistoryItem> _getMockHistory() {
    return [
      HistoryItem(
        date: '2024-01-15',
        type: 'AI Measurement',
        measurementCount: 8,
        thumbnail: Icons.straighten,
      ),
      HistoryItem(
        date: '2024-01-10',
        type: 'Manual Entry',
        measurementCount: 6,
        thumbnail: Icons.edit,
      ),
      HistoryItem(
        date: '2024-01-05',
        type: 'OCR Scan',
        measurementCount: 7,
        thumbnail: Icons.camera_alt,
      ),
    ];
  }
}

class _HistoryCard extends StatelessWidget {
  final HistoryItem item;

  const _HistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      onTap: () {
        Navigator.pushNamed(context, '/results');
      },
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppTheme.secondaryCoolMint.withOpacity(0.3),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Icon(
              item.thumbnail,
              size: AppConstants.iconL,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(width: AppConstants.spacingL),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.type,
                  style: AppTheme.h3,
                ),
                const SizedBox(height: AppConstants.spacingXS),
                Text(
                  item.date,
                  style: AppTheme.bodyMedium,
                ),
                const SizedBox(height: AppConstants.spacingXS),
                Text(
                  '${item.measurementCount} measurements',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: AppTheme.textGray,
          ),
        ],
      ),
    );
  }
}

class HistoryItem {
  final String date;
  final String type;
  final int measurementCount;
  final IconData thumbnail;

  HistoryItem({
    required this.date,
    required this.type,
    required this.measurementCount,
    required this.thumbnail,
  });
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/analytics_provider.dart';
import '../../theme.dart';

class AnalyticsTab extends StatefulWidget {
  const AnalyticsTab({super.key});

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AnalyticsProvider>(context, listen: false).loadUsage();
    });
  }

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsProvider>(context);

    if (analytics.isLoading) {
      return const Center(
        child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentAzure)),
      );
    }

    final summary = analytics.summary;
    if (summary == null) {
      return const Center(
        child: Text("Unable to load token logs. Check API connection settings."),
      );
    }

    final totalBudget = summary.totalCost + summary.remainingBudget;
    final budgetPercent = totalBudget > 0 ? (summary.totalCost / totalBudget).clamp(0.0, 1.0) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Token Budget & Telemetry", style: Theme.of(context).textTheme.displayMedium),
                    const SizedBox(height: 8),
                    const Text("Live stats on API usage, token limits, and estimated costs from OpenAI client calls."),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () => _confirmClearLogs(context, analytics),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorRed.withOpacity(0.15),
                  foregroundColor: AppTheme.errorRed,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppTheme.errorRed, width: 1.0),
                  ),
                ),
                icon: const Icon(Icons.delete_sweep_rounded, size: 20),
                label: const Text("Clear Logs", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Budget limit progress bar
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Monthly Cost Budget Limits", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(
                      "\$${summary.totalCost.toStringAsFixed(3)} / \$${totalBudget.toStringAsFixed(2)} Spent",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentAzure),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: budgetPercent,
                    minHeight: 12,
                    backgroundColor: AppTheme.cardDark,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      budgetPercent > 0.85 ? AppTheme.errorRed : AppTheme.accentViolet,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Remaining Budget:", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                    Text(
                      "\$${summary.remainingBudget.toStringAsFixed(3)}",
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold,
                        color: summary.remainingBudget < 1.0 ? AppTheme.errorRed : AppTheme.successGreen,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Metric Statistics Grid
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 800 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.5,
            children: [
              _buildMetricCard("Total Cost", "\$${summary.totalCost.toStringAsFixed(4)}", Icons.monetization_on_rounded, AppTheme.accentAzure),
              _buildMetricCard("Input Tokens", summary.totalInput.toString(), Icons.arrow_circle_right_rounded, AppTheme.accentViolet),
              _buildMetricCard("Output Tokens", summary.totalOutput.toString(), Icons.arrow_circle_left_rounded, AppTheme.accentViolet),
              _buildMetricCard("Total Invocations", summary.dailyLogs.length.toString(), Icons.bolt_rounded, AppTheme.successGreen),
            ],
          ),
          const SizedBox(height: 24),

          // Chart Display
          Container(
            height: 300,
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("API Cost Spend Over Time", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                Expanded(
                  child: summary.dailyLogs.isEmpty
                      ? const Center(child: Text("No data to plot"))
                      : LineChart(
                          LineChartData(
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: true,
                              horizontalInterval: 0.1,
                              verticalInterval: 1,
                              getDrawingHorizontalLine: (value) => const FlLine(color: AppTheme.borderLight, strokeWidth: 1),
                              getDrawingVerticalLine: (value) => const FlLine(color: AppTheme.borderLight, strokeWidth: 1),
                            ),
                            titlesData: const FlTitlesData(
                              show: true,
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42)),
                              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22)),
                            ),
                            borderData: FlBorderData(show: true, border: Border.all(color: AppTheme.borderLight, width: 1)),
                            minX: 0,
                            maxX: (summary.dailyLogs.length - 1).toDouble(),
                            minY: 0,
                            maxY: summary.dailyLogs.map((e) => e.cost).fold<double>(0.01, (prev, element) => prev > element ? prev : element) * 1.5,
                            lineBarsData: [
                              LineChartBarData(
                                spots: List.generate(summary.dailyLogs.length, (idx) {
                                  return FlSpot(idx.toDouble(), summary.dailyLogs[idx].cost);
                                }),
                                isCurved: true,
                                gradient: const LinearGradient(colors: [AppTheme.accentViolet, AppTheme.accentAzure]),
                                barWidth: 4,
                                isStrokeCapRound: true,
                                dotData: const FlDotData(show: true),
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    colors: [
                                      AppTheme.accentViolet.withOpacity(0.2),
                                      AppTheme.accentAzure.withOpacity(0.01),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // API Invocation Logs List
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("API Request Audits", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 16),
                summary.dailyLogs.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text("No logs recorded yet."),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: summary.dailyLogs.length,
                        separatorBuilder: (c, i) => const Divider(color: AppTheme.borderLight),
                        itemBuilder: (context, idx) {
                          final log = summary.dailyLogs[idx];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Row(
                              children: [
                                Icon(Icons.code_rounded, color: AppTheme.accentAzure, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(log.apiEndpoint, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      const SizedBox(height: 4),
                                      Text(
                                        "Model: ${log.model}  •  In/Out: ${log.inputTokens}/${log.outputTokens}",
                                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "\$${log.cost.toStringAsFixed(5)}",
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successGreen),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      log.createdAt.toString().substring(11, 16),
                                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassCardDecoration(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearLogs(BuildContext context, AnalyticsProvider provider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppTheme.obsidianBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppTheme.borderLight),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed),
              SizedBox(width: 12),
              Text("Clear Token Logs"),
            ],
          ),
          content: const Text(
            "Are you sure you want to clear all token usage logs and reset the budget? This action cannot be undone.",
            style: TextStyle(color: AppTheme.textMain),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel", style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                final success = await provider.clearUsage();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success 
                            ? "Token usage cleared successfully!" 
                            : "Failed to clear token usage.",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      backgroundColor: success ? AppTheme.successGreen : AppTheme.errorRed,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text("Clear", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
}

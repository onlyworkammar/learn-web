import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/study_provider.dart';
import '../api_client.dart';
import '../theme.dart';
import 'tabs/ingest_tab.dart';
import 'tabs/printer_tab.dart';
import 'tabs/analytics_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _activeTabIdx = 0;
  final _catNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<StudyProvider>(context, listen: false).loadCategories();
    });
  }

  @override
  void dispose() {
    _catNameController.dispose();
    super.dispose();
  }

  void _showAddCategoryDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.obsidianBg,
          title: const Text("Create Course Category", style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: _catNameController,
            decoration: const InputDecoration(
              labelText: "Category Name",
              hintText: "e.g., Mathematics, History",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: AppTheme.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentViolet),
              onPressed: () async {
                final name = _catNameController.text.trim();
                if (name.isNotEmpty) {
                  final study = Provider.of<StudyProvider>(context, listen: false);
                  final success = await study.addCategory(name);
                  if (success) {
                    _catNameController.clear();
                    if (context.mounted) Navigator.pop(context);
                  }
                }
              },
              child: const Text("Create", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        bool tempMock = ApiClient.useMock;
        final tempUrlController = TextEditingController(text: ApiClient.baseUrl);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.obsidianBg,
              title: const Text("Developer Settings", style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    title: const Text("Use Mock Data"),
                    subtitle: const Text("Simulate server calls offline"),
                    value: tempMock,
                    activeColor: AppTheme.accentAzure,
                    onChanged: (val) {
                      setDialogState(() {
                        tempMock = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: tempUrlController,
                    decoration: const InputDecoration(
                      labelText: "Backend API Endpoint URL",
                    ),
                    enabled: !tempMock,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel", style: TextStyle(color: AppTheme.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentViolet),
                  onPressed: () async {
                    await ApiClient.saveSettings(tempMock, tempUrlController.text.trim());
                    if (context.mounted) {
                      Provider.of<StudyProvider>(context, listen: false).loadCategories();
                      Navigator.pop(context);
                    }
                  },
                  child: const Text("Save Settings", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 900;

    final tabs = [
      const IngestTab(),
      const PrinterTab(),
      const AnalyticsTab(),
    ];

    return Scaffold(
      drawer: isDesktop ? null : _buildDrawer(),
      appBar: AppBar(
        backgroundColor: AppTheme.obsidianBg,
        title: Row(
          children: [
            const Icon(Icons.auto_awesome_mosaic_rounded, color: AppTheme.accentAzure),
            const SizedBox(width: 12),
            Text(
              "SCREENSHOT AGENT",
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.2,
                foreground: Paint()
                  ..shader = AppTheme.primaryGradient.createShader(
                    const Rect.fromLTWH(0.0, 0.0, 200.0, 70.0),
                  ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_suggest_rounded, color: AppTheme.textMuted),
            tooltip: "Settings",
            onPressed: _showSettingsDialog,
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppTheme.errorRed),
            tooltip: "Logout",
            onPressed: auth.logout,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        children: [
          if (isDesktop) _buildSidebarRail(auth),
          Expanded(
            child: Container(
              color: AppTheme.darkBg,
              child: tabs[_activeTabIdx],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : BottomNavigationBar(
              currentIndex: _activeTabIdx,
              selectedItemColor: AppTheme.accentAzure,
              unselectedItemColor: AppTheme.textMuted,
              backgroundColor: AppTheme.obsidianBg,
              type: BottomNavigationBarType.fixed,
              onTap: (idx) => setState(() => _activeTabIdx = idx),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.cloud_upload_rounded), label: "Ingest"),
                BottomNavigationBarItem(icon: Icon(Icons.print_rounded), label: "Printer"),
                BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: "Telemetry"),
              ],
            ),
    );
  }

  Widget _buildSidebarRail(AuthProvider auth) {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: AppTheme.obsidianBg,
        border: Border(right: BorderSide(color: AppTheme.borderLight)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          // User quick summary box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.glassCardDecoration(color: AppTheme.cardDark.withOpacity(0.4)),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.accentViolet.withOpacity(0.2),
                    child: const Icon(Icons.person_outline_rounded, color: AppTheme.accentAzure),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Operator", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                        const SizedBox(height: 2),
                        Text(
                          auth.phoneNumber ?? "Guest",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),

          // Sidebar Navigation items
          _buildSidebarNavItem(0, "Ingest Materials", Icons.cloud_upload_outlined, Icons.cloud_upload_rounded),
          _buildSidebarNavItem(1, "Thermal Printer", Icons.print_outlined, Icons.print_rounded),
          _buildSidebarNavItem(2, "Telemetry Usage", Icons.bar_chart_outlined, Icons.bar_chart_rounded),
          
          const Spacer(),
          
          // Action button to Add Category
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.accentAzure),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _showAddCategoryDialog,
              icon: const Icon(Icons.add_box_rounded, color: AppTheme.accentAzure),
              label: const Text("ADD CATEGORY", style: TextStyle(color: AppTheme.accentAzure, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarNavItem(int index, String label, IconData outlineIcon, IconData filledIcon) {
    final isSelected = _activeTabIdx == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      child: InkWell(
        onTap: () => setState(() => _activeTabIdx = index),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.accentViolet.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isSelected ? Border.all(color: AppTheme.accentViolet.withOpacity(0.3)) : null,
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? filledIcon : outlineIcon,
                color: isSelected ? AppTheme.accentAzure : AppTheme.textMuted,
              ),
              const SizedBox(width: 16),
              Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppTheme.obsidianBg,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppTheme.darkBg),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_mosaic_rounded, color: AppTheme.accentAzure, size: 28),
                const SizedBox(width: 12),
                Text(
                  "SCREENSHOT AGENT",
                  style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload_rounded),
            title: const Text("Ingest Materials"),
            onTap: () {
              setState(() => _activeTabIdx = 0);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.print_rounded),
            title: const Text("Thermal Printer"),
            onTap: () {
              setState(() => _activeTabIdx = 1);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.bar_chart_rounded),
            title: const Text("Telemetry Usage"),
            onTap: () {
              setState(() => _activeTabIdx = 2);
              Navigator.pop(context);
            },
          ),
          const Spacer(),
          ListTile(
            leading: const Icon(Icons.add_box_rounded, color: AppTheme.accentAzure),
            title: const Text("Add Category", style: TextStyle(color: AppTheme.accentAzure)),
            onTap: () {
              Navigator.pop(context);
              _showAddCategoryDialog();
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

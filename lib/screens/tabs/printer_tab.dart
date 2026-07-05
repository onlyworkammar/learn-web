import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/study_provider.dart';
import '../../theme.dart';
import '../../api_client.dart';

class PrinterTab extends StatefulWidget {
  const PrinterTab({super.key});

  @override
  State<PrinterTab> createState() => _PrinterTabState();
}

class _PrinterTabState extends State<PrinterTab> {
  DateTime _selectedDate = DateTime.now();
  final _dateController = TextEditingController();

  PlatformFile? _selectedImageFile;
  bool _localLoading = false;
  String? _uploadStatus;
  String? _previewUrl;

  @override
  void initState() {
    super.initState();
    _updateDateText();
    _previewUrl = "${ApiClient.baseUrl}/screenshot/download";
  }

  void _updateDateText() {
    _dateController.text = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  void _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp'],
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _selectedImageFile = result.files.first;
        _uploadStatus = null;
      });
    }
  }

  void _uploadImage() async {
    if (_selectedImageFile == null) return;
    setState(() {
      _localLoading = true;
      _uploadStatus = null;
    });

    final study = Provider.of<StudyProvider>(context, listen: false);
    final success = await study.uploadScreenshotFile(
      _selectedImageFile!.bytes!,
      _selectedImageFile!.name,
    );

    setState(() {
      _localLoading = false;
      if (success) {
        final result = study.uploadResult;
        _uploadStatus = "Uploaded! Scaled to: ${result?['scaled_size']}";
        _previewUrl = "${ApiClient.baseUrl}/screenshot/download?t=${DateTime.now().millisecondsSinceEpoch}";
        _selectedImageFile = null;
      } else {
        _uploadStatus = "Upload failed. Please check backend connection.";
      }
    });
  }

  void _generate() async {
    final study = Provider.of<StudyProvider>(context, listen: false);
    final normalizedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final day = normalizedDate.millisecondsSinceEpoch;
    await study.generateNumerical(day);
  }

  void _copyToClipboard() {
    final study = Provider.of<StudyProvider>(context, listen: false);
    Clipboard.setData(ClipboardData(text: study.latestPrinterFormat));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Printer format copied to clipboard!"),
        backgroundColor: AppTheme.successGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final study = Provider.of<StudyProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("58mm Thermal Printer Assignments", style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          const Text("Generate complex numerical assignments formatted specifically to fit 58mm width paper column (max 32 characters per line)."),
          const SizedBox(height: 24),

          // Control and Input Card
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Specify Study Date", style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _dateController,
                            readOnly: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                  setState(() {
                                    _selectedDate = picked;
                                    _updateDateText();
                                  });
                              }
                            },
                            decoration: const InputDecoration(
                              suffixIcon: Icon(Icons.calendar_today_rounded, color: AppTheme.accentAzure),
                              hintText: "Select date",
                            ),
                          ),
                          const SizedBox(height: 24),
                          study.isGeneratingNumerical
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentAzure)),
                                  ),
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 50,
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.primaryGradient,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          onPressed: _generate,
                                          icon: const Icon(Icons.print_disabled_rounded, color: Colors.white),
                                          label: const Text("GENERATE & FORMAT ASSIGNMENT", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                          const SizedBox(height: 16),
                          TextButton.icon(
                            onPressed: study.loadLatestNumerical,
                            icon: const Icon(Icons.history_toggle_off_rounded, color: AppTheme.accentAzure),
                            label: const Text("LOAD LATEST PRINT COPY", style: TextStyle(color: AppTheme.accentAzure)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Thermal Printer Image Upload", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 8),
                          const Text("Upload a slide or screenshot to resize/scale it to exactly 384 pixels width (optimized for 58mm printer pages).", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(color: Colors.white.withOpacity(0.12)),
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: _pickImage,
                                  icon: const Icon(Icons.photo_library_rounded, color: AppTheme.accentAzure),
                                  label: Text(_selectedImageFile == null ? "Select Image" : "Change Image"),
                                ),
                              ),
                              if (_selectedImageFile != null) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: AppTheme.primaryGradient,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      onPressed: _localLoading ? null : _uploadImage,
                                      icon: _localLoading 
                                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                          : const Icon(Icons.cloud_upload_rounded, color: Colors.white),
                                      label: const Text("Upload Screenshot", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (_selectedImageFile != null) ...[
                            const SizedBox(height: 12),
                            Text("Selected: ${_selectedImageFile!.name} (${(_selectedImageFile!.size / 1024).toStringAsFixed(1)} KB)", style: const TextStyle(fontSize: 12, color: Colors.white70)),
                          ],
                          if (_uploadStatus != null) ...[
                            const SizedBox(height: 16),
                            Text(_uploadStatus!, style: TextStyle(fontSize: 13, color: _uploadStatus!.contains("failed") ? AppTheme.errorRed : AppTheme.successGreen, fontWeight: FontWeight.w600)),
                          ],
                          if (_previewUrl != null) ...[
                            const SizedBox(height: 24),
                            const Divider(color: Colors.white10),
                            const SizedBox(height: 16),
                            const Text("Scaled Image Preview (384px Width)", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white70)),
                            const SizedBox(height: 12),
                            Center(
                              child: Container(
                                constraints: const BoxConstraints(maxHeight: 250),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    _previewUrl!,
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Padding(
                                        padding: EdgeInsets.all(24.0),
                                        child: Text("No scaled image found on server.", style: TextStyle(color: Colors.white54, fontSize: 12)),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),

              // Mock Thermal Printer Display Card
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    const Text("58MM THERMAL RECEIPT PREVIEW", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                    const SizedBox(height: 16),
                    Container(
                      width: 290,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.5),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Tear-off zig-zag effect representation
                          Container(
                            height: 10,
                            color: Colors.grey[300],
                            width: double.infinity,
                            child: CustomPaint(
                              painter: ZigZagPainter(),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                study.latestPrinterFormat.isEmpty
                                    ? "================================\n"
                                      "     NO ACTIVE WORK ASSIGNED     \n"
                                      "================================\n"
                                      "Select category, day number,\n"
                                      "and generate an assignment.\n"
                                      "--------------------------------\n"
                                      "Monospaced column widths will\n"
                                      "preview here automatically.\n"
                                      "================================"
                                    : study.latestPrinterFormat,
                                style: const TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 13.5,
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            height: 10,
                            color: Colors.grey[300],
                            child: CustomPaint(
                              painter: ZigZagPainter(isBottom: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (study.latestPrinterFormat.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cardDark,
                          side: const BorderSide(color: AppTheme.borderLight),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _copyToClipboard,
                        icon: const Icon(Icons.copy_rounded, color: AppTheme.accentAzure),
                        label: const Text("COPY RECEIPT CODE", style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ZigZagPainter extends CustomPainter {
  final bool isBottom;
  ZigZagPainter({this.isBottom = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.darkBg
      ..style = PaintingStyle.fill;

    final path = Path();
    double x = 0;
    double y = isBottom ? 0 : size.height;
    double step = 8;

    path.moveTo(0, isBottom ? size.height : 0);
    path.lineTo(0, y);

    while (x < size.width) {
      x += step;
      y = (y == 0) ? size.height : 0;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, isBottom ? size.height : 0);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

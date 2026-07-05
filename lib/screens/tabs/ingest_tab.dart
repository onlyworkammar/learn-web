import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../api_client.dart';
import '../../providers/study_provider.dart';
import '../../theme.dart';
import '../../models.dart';

class IngestTab extends StatefulWidget {
  const IngestTab({super.key});

  @override
  State<IngestTab> createState() => _IngestTabState();
}

class _IngestTabState extends State<IngestTab> {
  DateTime _selectedDate = DateTime.now();
  final _dateController = TextEditingController();
  final _transcriptController = TextEditingController();
  final _commentsController = TextEditingController();
  List<PlatformFile> _screenshotFiles = [];
  List<PlatformFile> _transcriptFiles = [];
  bool _uploadingScreenshots = true; // Toggle between screenshots and transcript input tabs

  @override
  void initState() {
    super.initState();
    _updateDateText();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final study = Provider.of<StudyProvider>(context, listen: false);
      study.loadIngestedConcepts();
    });
  }

  void _updateDateText() {
    _dateController.text = "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _dateController.dispose();
    _transcriptController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  void _pickFiles(bool isTranscriptImage) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (result != null) {
      setState(() {
        if (isTranscriptImage) {
          _transcriptFiles.addAll(result.files);
        } else {
          _screenshotFiles.addAll(result.files);
        }
      });
    }
  }

  void _submitIngest() async {
    final study = Provider.of<StudyProvider>(context, listen: false);
    if (study.selectedCategory == null || study.selectedCategory!.name == "All Categories" || study.selectedCategory!.name.toLowerCase() == "default") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select category"), backgroundColor: AppTheme.errorRed),
      );
      return;
    }
    final normalizedDate = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final day = normalizedDate.millisecondsSinceEpoch;
    final commentsStr = _commentsController.text.trim();
    final comments = commentsStr.isEmpty ? null : commentsStr;

    if (_uploadingScreenshots) {
      if (_screenshotFiles.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select at least one screenshot"), backgroundColor: AppTheme.errorRed),
        );
        return;
      }
      final fileBytes = _screenshotFiles.map((e) => e.bytes!).toList();
      final fileNames = _screenshotFiles.map((e) => e.name).toList();
      await study.uploadScreenshot(day, fileBytes, fileNames, comments: comments);
    } else {
      if (_transcriptController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please enter Udemy transcript text"), backgroundColor: AppTheme.errorRed),
        );
        return;
      }
      final fileBytes = _transcriptFiles.map((e) => e.bytes!).toList();
      final fileNames = _transcriptFiles.map((e) => e.name).toList();
      await study.uploadTranscript(day, _transcriptController.text.trim(), fileBytes, fileNames, comments: comments);
    }
  }

  @override
  Widget build(BuildContext context) {
    final study = Provider.of<StudyProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Ingest Course Material", style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 8),
          const Text("Upload slides, screenshots, or transcripts to extract educational concepts and quiz questions."),
          const SizedBox(height: 24),

          // Controls Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.glassCardDecoration(color: AppTheme.obsidianBg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Selected Course Category", style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          study.categories.isEmpty
                              ? const Text("No categories. Create one first!")
                              : Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: AppTheme.borderLight),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: study.selectedCategory?.id,
                                      isExpanded: true,
                                      dropdownColor: AppTheme.cardDark,
                                      onChanged: (id) {
                                        final cat = study.categories.firstWhere((x) => x.id == id);
                                        study.setSelectedCategory(cat);
                                      },
                                      items: study.categories.map((c) {
                                        return DropdownMenuItem(value: c.id, child: Text(c.name));
                                      }).toList(),
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Study Date", style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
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
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Ingestion Method Selector Tabs
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text("Screenshot Uploads"),
                      selected: _uploadingScreenshots,
                      selectedColor: AppTheme.accentViolet.withOpacity(0.3),
                      checkmarkColor: AppTheme.accentAzure,
                      onSelected: (val) => setState(() => _uploadingScreenshots = true),
                    ),
                    const SizedBox(width: 12),
                    ChoiceChip(
                      label: const Text("Udemy Transcript"),
                      selected: !_uploadingScreenshots,
                      selectedColor: AppTheme.accentViolet.withOpacity(0.3),
                      checkmarkColor: AppTheme.accentAzure,
                      onSelected: (val) => setState(() => _uploadingScreenshots = false),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Sub-Form Ingestion Inputs
                _uploadingScreenshots
                    ? _buildScreenshotForm()
                    : _buildTranscriptForm(),
                const SizedBox(height: 24),

                // Comments input field
                const Text("Comments / Notes (Optional)", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: _commentsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: "Add custom comments, page references, or other notes...",
                  ),
                ),
                const SizedBox(height: 32),

                // Ingest Action Button
                study.isIngesting
                    ? const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentAzure),
                        ),
                      )
                    : Container(
                        height: 50,
                        width: double.infinity,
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
                          onPressed: _submitIngest,
                          icon: const Icon(Icons.rocket_launch_rounded, color: Colors.white),
                          label: const Text("EXTRACT & GENERATE QUESTIONS", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Ingestion Response Results Card
          if (study.ingestResult != null) ...[
            _buildResultDisplay(study.ingestResult!),
            const SizedBox(height: 32),
          ],

          const Divider(color: Colors.white10),
          const SizedBox(height: 24),
          _buildIngestedList(context, study),
        ],
      ),
    );
  }

  Widget _buildIngestedList(BuildContext context, StudyProvider study) {
    if (study.selectedCategory == null) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Already Ingested Concepts",
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "Materials currently active in the spaced repetition loop for ${study.selectedCategory!.name}",
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
            if (study.isLoadingIngested)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentAzure),
              )
            else
              Text(
                "${study.ingestedConcepts.length} concepts",
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentAzure),
              ),
          ],
        ),
        const SizedBox(height: 20),
        study.isLoadingIngested && study.ingestedConcepts.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.0),
                  child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentAzure)),
                ),
              )
            : study.ingestedConcepts.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: AppTheme.glassCardDecoration(color: AppTheme.cardDark),
                    child: const Column(
                      children: [
                        Icon(Icons.folder_open_rounded, size: 40, color: AppTheme.textMuted),
                        SizedBox(height: 12),
                        Text(
                          "No concepts ingested for this category yet.",
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textMuted),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Upload screenshots or Udemy transcripts above to start extracting material.",
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Container(
                    decoration: AppTheme.glassCardDecoration(color: AppTheme.cardDark),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: study.ingestedConcepts.length,
                      separatorBuilder: (context, index) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, idx) {
                        final concept = study.ingestedConcepts[idx];
                        return ExpansionTile(
                          iconColor: AppTheme.accentAzure,
                          collapsedIconColor: Colors.white70,
                          title: Text(
                            concept.title,
                            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(concept.formattedDay, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                              if (concept.comments != null && concept.comments!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  "Comments: ${concept.comments}",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: AppTheme.accentAzure,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.errorRed, size: 20),
                                tooltip: "Delete concept",
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text("Delete Concept"),
                                      content: const Text(
                                        "Are you sure you want to delete this concept? This will permanently remove all associated quiz questions and review history.",
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx, false),
                                          child: const Text("Cancel"),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx, true),
                                          style: TextButton.styleFrom(foregroundColor: AppTheme.errorRed),
                                          child: const Text("Delete"),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    final success = await study.deleteConcept(concept.id);
                                    if (success) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text("Concept deleted successfully"),
                                          backgroundColor: AppTheme.successGreen,
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text("Failed to delete concept"),
                                          backgroundColor: AppTheme.errorRed,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                              const Icon(Icons.expand_more_rounded, color: Colors.white60),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 20.0, top: 4.0),
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      concept.description,
                                      style: TextStyle(height: 1.4, color: Colors.white.withOpacity(0.85)),
                                    ),
                                    const SizedBox(height: 16),
                                    if (concept.images.isNotEmpty) ...[
                                      const Text(
                                        "Supporting Images:",
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textMuted),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        height: 100,
                                        child: ListView.builder(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: concept.images.length,
                                          itemBuilder: (context, imgIdx) {
                                            final img = concept.images[imgIdx];
                                            final rootUrl = ApiClient.baseUrl.replaceAll('/api/v1', '');
                                            final fullImageUrl = "$rootUrl${img.imageUrl}";
                                            return Padding(
                                              padding: const EdgeInsets.only(right: 12.0),
                                              child: InkWell(
                                                onTap: () {
                                                  showDialog(
                                                    context: context,
                                                    builder: (context) => Dialog(
                                                      backgroundColor: AppTheme.obsidianBg,
                                                      child: Column(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          AppBar(
                                                            backgroundColor: Colors.transparent,
                                                            elevation: 0,
                                                            leading: IconButton(
                                                              icon: const Icon(Icons.close_rounded, color: Colors.white),
                                                              onPressed: () => Navigator.pop(context),
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding: const EdgeInsets.all(16.0),
                                                            child: Image.network(
                                                              fullImageUrl,
                                                              fit: BoxFit.contain,
                                                              errorBuilder: (context, error, stackTrace) =>
                                                                  const Center(child: Text("Error loading image")),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  );
                                                },
                                                borderRadius: BorderRadius.circular(8),
                                                child: Container(
                                                  width: 100,
                                                  height: 100,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(color: AppTheme.borderLight),
                                                    image: DecorationImage(
                                                      image: NetworkImage(fullImageUrl),
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        study.isUploadingConceptImages
                                            ? const SizedBox(
                                                width: 150,
                                                height: 36,
                                                child: Center(
                                                  child: CircularProgressIndicator(strokeWidth: 3, color: AppTheme.accentAzure),
                                                ),
                                              )
                                            : ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppTheme.accentViolet.withOpacity(0.2),
                                                  foregroundColor: Colors.white,
                                                  side: BorderSide(color: AppTheme.accentViolet.withOpacity(0.4)),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                ),
                                                onPressed: () async {
                                                  final result = await FilePicker.platform.pickFiles(
                                                    allowMultiple: true,
                                                    type: FileType.custom,
                                                    allowedExtensions: ['jpg', 'jpeg', 'png'],
                                                  );
                                                  if (result != null && result.files.isNotEmpty) {
                                                    final fileBytes = result.files.map((e) => e.bytes!).toList();
                                                    final fileNames = result.files.map((e) => e.name).toList();
                                                    final success = await study.uploadConceptImages(
                                                      concept.id,
                                                      fileBytes,
                                                      fileNames,
                                                    );
                                                    if (success) {
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(
                                                            content: Text("Images uploaded successfully"),
                                                            backgroundColor: AppTheme.successGreen,
                                                          ),
                                                        );
                                                      }
                                                    } else {
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(context).showSnackBar(
                                                          const SnackBar(
                                                            content: Text("Failed to upload images"),
                                                            backgroundColor: AppTheme.errorRed,
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  }
                                                },
                                                icon: const Icon(Icons.add_photo_alternate_rounded, size: 16),
                                                label: const Text("Upload Concept Images"),
                                              ),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppTheme.errorRed,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          ),
                                          onPressed: () async {
                                            final confirm = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                backgroundColor: AppTheme.obsidianBg,
                                                title: const Text("Delete All Data for Day"),
                                                content: Text(
                                                  "Are you sure you want to delete all concepts, questions, and telemetry logs ingested under this category for ${concept.formattedDay}? This action cannot be undone.",
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(ctx, false),
                                                    child: const Text("Cancel", style: TextStyle(color: AppTheme.textMuted)),
                                                  ),
                                                  TextButton(
                                                    onPressed: () => Navigator.pop(ctx, true),
                                                    style: TextButton.styleFrom(foregroundColor: AppTheme.errorRed),
                                                    child: const Text("Delete All"),
                                                  ),
                                                ],
                                              ),
                                            );
                                            if (confirm == true) {
                                              final success = await study.deleteCategoryDayData(
                                                study.selectedCategory!.id,
                                                concept.dayNumber,
                                              );
                                              if (success) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(
                                                      content: Text("All day data deleted successfully"),
                                                      backgroundColor: AppTheme.successGreen,
                                                    ),
                                                  );
                                                }
                                              } else {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(
                                                      content: Text("Failed to delete day data"),
                                                      backgroundColor: AppTheme.errorRed,
                                                    ),
                                                  );
                                                }
                                              }
                                            }
                                          },
                                          icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                                          label: const Text("Delete All Data for Day"),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
      ],
    );
  }

  Widget _buildScreenshotForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Select Course Screenshots (JPG/PNG)", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => _pickFiles(false),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(32),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.accentAzure.withOpacity(0.5)),
              borderRadius: BorderRadius.circular(12),
              color: AppTheme.accentAzure.withOpacity(0.02),
            ),
            child: const Column(
              children: [
                Icon(Icons.add_photo_alternate_outlined, size: 48, color: AppTheme.accentAzure),
                SizedBox(height: 12),
                Text("Drag & Drop or Click to Browse images", style: TextStyle(color: AppTheme.accentAzure, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        if (_screenshotFiles.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text("Files Ready to Ingest:", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _screenshotFiles.length,
            itemBuilder: (context, idx) {
              final file = _screenshotFiles[idx];
              return ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(file.name),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppTheme.errorRed),
                  onPressed: () {
                    setState(() {
                      _screenshotFiles.removeAt(idx);
                    });
                  },
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildTranscriptForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Paste Udemy Course Transcript Text", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(
          controller: _transcriptController,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: "Paste transcript timeline or raw subtitles...",
          ),
        ),
        const SizedBox(height: 20),
        const Text("Attach Slides/Screenshots (Optional)", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => _pickFiles(true),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.borderLight),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.attach_file_rounded),
                SizedBox(width: 8),
                Text("Attach files to sync slide context"),
              ],
            ),
          ),
        ),
        if (_transcriptFiles.isNotEmpty) ...[
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _transcriptFiles.length,
            itemBuilder: (context, idx) {
              final file = _transcriptFiles[idx];
              return ListTile(
                leading: const Icon(Icons.image_outlined),
                title: Text(file.name),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    setState(() {
                      _transcriptFiles.removeAt(idx);
                    });
                  },
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildResultDisplay(IngestResult result) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.glassCardDecoration(color: AppTheme.cardDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppTheme.successGreen, size: 28),
              const SizedBox(width: 12),
              Text("Extraction Completed Successfully", style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 24),
          Text("Extracted Concepts (${result.concepts.length})", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          ...result.concepts.map((concept) {
            return ExpansionTile(
              title: Text(concept.title, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.accentAzure)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(concept.formattedDay),
                  if (concept.comments != null && concept.comments!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      "Comments: ${concept.comments}",
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.white70),
                    ),
                  ],
                ],
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(concept.description, style: const TextStyle(height: 1.4)),
                ),
              ],
            );
          }),
          const SizedBox(height: 24),
          Text("Generated Study Questions (${result.questions.length})", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          ...result.questions.map((q) {
            return ListTile(
              leading: Icon(q.isNumerical ? Icons.calculate_rounded : Icons.quiz_rounded, color: AppTheme.accentViolet),
              title: Text(q.questionText),
              subtitle: Text("Answer Key: ${q.expectedAnswer}"),
            );
          }),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/classroom_session_controller.dart';
import '../theme/nexora_theme.dart';

/// Collaborative stage supporting freehand whiteboard, live typed explanation,
/// lecture slide deck, and WebRTC screen capture.
class WhiteboardStage extends StatefulWidget {
  const WhiteboardStage({super.key, required this.controller});

  final ClassroomSessionController controller;

  @override
  State<WhiteboardStage> createState() => _WhiteboardStageState();
}

class _WhiteboardStageState extends State<WhiteboardStage> {
  late final TextEditingController _notesController;
  bool _showNotesPane = true;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: widget.controller.typedExplanation,
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final canEdit = c.isLocalUserLecturer;

    return Container(
      decoration: BoxDecoration(
        color: NexoraColors.navySurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: NexoraColors.electricPurple.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          _StageHeader(
            controller: c,
            onMinimize: () => c.setStageFocused(false),
            onClose: c.closePresentationStage,
          ),
          const Divider(height: 1, color: NexoraColors.navyCardBorder),
          Expanded(
            child: switch (c.stageMode) {
              PresentationStageMode.whiteboard => _buildWhiteboardBody(
                c,
                canEdit,
              ),
              PresentationStageMode.slides => _buildSlidesBody(c, canEdit),
              PresentationStageMode.screenShare => _buildScreenShareBody(c),
              PresentationStageMode.none => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWhiteboardBody(ClassroomSessionController c, bool canEdit) {
    const colors = [
      Color(0xFF38BDF8),
      Color(0xFFFFFFFF),
      Color(0xFF8B6EFF),
      Color(0xFF22C55E),
      Color(0xFFF59E0B),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...colors.map((color) {
                final selected = c.penColor == color;
                return InkWell(
                  onTap: canEdit ? () => c.setPenColor(color) : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: NexoraColors.electricPurple,
                              width: 2.5,
                            )
                          : Border.all(color: Colors.white24),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 4),
              if (canEdit) ...[
                IconButton(
                  tooltip: 'Undo stroke',
                  onPressed: c.strokes.isNotEmpty ? c.undoStroke : null,
                  icon: const Icon(Icons.undo, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Clear board',
                  onPressed: c.strokes.isNotEmpty ? c.clearWhiteboard : null,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
              FilterChip(
                label: Text(_showNotesPane ? 'Hide Typed Notes' : 'Live Notes'),
                selected: _showNotesPane,
                onSelected: (v) => setState(() => _showNotesPane = v),
              ),
              if (c.isLecturerTyping)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: NexoraColors.deepPurple.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Explanation active',
                    style: TextStyle(
                      color: NexoraColors.activeSpeakerCyan,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 620;
              final canvas = _DrawingCanvas(
                strokes: c.strokes,
                activeStroke: c.activeStroke,
                enabled: canEdit,
                onStart: c.startStroke,
                onUpdate: c.appendStrokePoint,
                onEnd: c.endStroke,
              );

              if (!_showNotesPane) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: canvas,
                );
              }

              final notesPane = _LiveExplanationPane(
                controller: _notesController,
                canEdit: canEdit,
                typedText: c.typedExplanation,
                onChanged: c.updateTypedExplanation,
              );

              if (isWide) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(flex: 3, child: canvas),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: notesPane),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  children: [
                    Expanded(flex: 3, child: canvas),
                    const SizedBox(height: 8),
                    Expanded(flex: 2, child: notesPane),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSlidesBody(ClassroomSessionController c, bool canEdit) {
    final slide = c.currentSlide;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: NexoraColors.heroGradient,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: NexoraColors.navyCardBorder),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slide.title,
                      style: const TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...slide.bulletPoints.map(
                      (point) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Icon(
                                Icons.circle,
                                size: 7,
                                color: NexoraColors.activeSpeakerCyan,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                point,
                                style: const TextStyle(
                                  color: NexoraColors.textPrimary,
                                  fontSize: 14.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (slide.footerNote != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        slide.footerNote!,
                        style: const TextStyle(
                          color: NexoraColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Slide ${c.currentSlideIndex + 1} of ${c.slides.length}',
                style: const TextStyle(
                  color: NexoraColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: canEdit && c.currentSlideIndex > 0
                    ? c.previousSlide
                    : null,
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Prev'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: canEdit && c.currentSlideIndex < c.slides.length - 1
                    ? c.nextSlide
                    : null,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScreenShareBody(ClassroomSessionController c) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          color: Colors.black,
          child: c.mediaService.buildScreenShareView(
            placeholderBuilder: (_) => const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.screen_share_outlined,
                      size: 38,
                      color: NexoraColors.textSecondary,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Screen share stream inactive',
                      style: TextStyle(color: NexoraColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StageHeader extends StatelessWidget {
  const _StageHeader({
    required this.controller,
    required this.onMinimize,
    required this.onClose,
  });

  final ClassroomSessionController controller;
  final VoidCallback onMinimize;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          const Icon(
            Icons.present_to_all,
            size: 18,
            color: NexoraColors.activeSpeakerCyan,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ModeTab(
                    label: 'Whiteboard',
                    selected:
                        controller.stageMode ==
                        PresentationStageMode.whiteboard,
                    onTap: () => controller.openPresentationStage(
                      PresentationStageMode.whiteboard,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ModeTab(
                    label: 'Slides',
                    selected:
                        controller.stageMode == PresentationStageMode.slides,
                    onTap: () => controller.openPresentationStage(
                      PresentationStageMode.slides,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ModeTab(
                    label: 'Screen Share',
                    selected:
                        controller.stageMode ==
                        PresentationStageMode.screenShare,
                    onTap: () => controller.openPresentationStage(
                      PresentationStageMode.screenShare,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Minimize stage (keep video main)',
            onPressed: onMinimize,
            icon: const Icon(Icons.unfold_less, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            tooltip: 'Close presentation',
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? NexoraColors.deepPurple
              : NexoraColors.navySurfaceElevated,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : NexoraColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DrawingCanvas extends StatelessWidget {
  const _DrawingCanvas({
    required this.strokes,
    required this.activeStroke,
    required this.enabled,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final List<WhiteboardStroke> strokes;
  final WhiteboardStroke? activeStroke;
  final bool enabled;
  final ValueChanged<Offset> onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0B1228),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: NexoraColors.navyCardBorder),
        ),
        child: GestureDetector(
          onPanStart: enabled ? (d) => onStart(d.localPosition) : null,
          onPanUpdate: enabled ? (d) => onUpdate(d.localPosition) : null,
          onPanEnd: enabled ? (_) => onEnd() : null,
          child: CustomPaint(
            painter: _WhiteboardPainter(
              strokes: strokes,
              activeStroke: activeStroke,
            ),
            child: Stack(
              children: [
                if (strokes.isEmpty && activeStroke == null)
                  Center(
                    child: Text(
                      enabled
                          ? 'Draw diagrams or equations here'
                          : 'Waiting for lecturer whiteboard notes',
                      style: const TextStyle(
                        color: NexoraColors.textMuted,
                        fontSize: 13,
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

class _WhiteboardPainter extends CustomPainter {
  const _WhiteboardPainter({required this.strokes, required this.activeStroke});

  final List<WhiteboardStroke> strokes;
  final WhiteboardStroke? activeStroke;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...strokes, if (activeStroke != null) activeStroke!];

    for (final stroke in all) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(
          stroke.points.first,
          stroke.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }

      final path = Path()
        ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.activeStroke != activeStroke;
}

class _LiveExplanationPane extends StatelessWidget {
  const _LiveExplanationPane({
    required this.controller,
    required this.canEdit,
    required this.typedText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool canEdit;
  final String typedText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NexoraColors.navySurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NexoraColors.navyCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.notes, size: 16, color: NexoraColors.electricPurple),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Live Explanation & Notes',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: NexoraColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: canEdit
                ? TextField(
                    controller: controller,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Type formulas, definitions, or live code explanations...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: onChanged,
                  )
                : SingleChildScrollView(
                    child: Text(
                      typedText.trim().isEmpty
                          ? 'No typed notes from the lecturer yet.'
                          : typedText,
                      style: TextStyle(
                        color: typedText.trim().isEmpty
                            ? NexoraColors.textMuted
                            : NexoraColors.textPrimary,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

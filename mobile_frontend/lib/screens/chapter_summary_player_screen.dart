import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/navigation_widgets.dart';

/// Screen 8: Chapter Summary & Player in clean empty state matching Figma layout.
class ChapterSummaryPlayerScreen extends StatefulWidget {
  const ChapterSummaryPlayerScreen({super.key});

  @override
  State<ChapterSummaryPlayerScreen> createState() =>
      _ChapterSummaryPlayerScreenState();
}

class _ChapterSummaryPlayerScreenState
    extends State<ChapterSummaryPlayerScreen> {
  bool _followVoice = true;
  String _selectedSpeed = '1.0x';

  void _showNoAudioMessage() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('No audio generated yet for playback.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;

    return ResponsiveMobileScaffold(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontalPadding,
        AppSpacing.md,
        AppSpacing.screenHorizontalPadding,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UserSubPageTopBar(title: 'Active Reader Player'),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        size: 16,
                        color: palette.textSecondary,
                      ),
                      label: Text(
                        'Book Details',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                    const SoftPillBadge(
                      icon: Icons.auto_awesome_outlined,
                      label: 'Summarized Audiobook',
                      fontSize: 11,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Chapter Summary',
                  style: textTheme.headlineSmall?.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  'No chapter selected',
                  style: textTheme.bodyMedium?.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: palette.infoSoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: palette.infoBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.record_voice_over_outlined,
                        size: 15,
                        color: palette.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'No voice active',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.hourglass_empty_rounded,
                        size: 14,
                        color: palette.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '0 min read',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 120,
                  decoration: BoxDecoration(
                    color: palette.tintedCard,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.article_outlined,
                        size: 30,
                        color: palette.primary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No summary available',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Upload and process a document to view chapter summaries here.',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SoftCalloutBox(
                  icon: Icons.lightbulb_outline_rounded,
                  title: 'KEY TAKEAWAY',
                  backgroundColor: palette.infoSoft,
                  borderColor: palette.infoBorder,
                  child: Text(
                    'Key takeaways will appear here once a chapter summary is generated.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SurfaceCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderRadius: AppRadii.xl,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.subtitles_outlined,
                          size: 18,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Follow Voice (Auto-Scroll)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: _followVoice,
                      onChanged: (value) {
                        setState(() {
                          _followVoice = value;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 4,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: 0,
                    onChanged: null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '00:00',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textMuted,
                        ),
                      ),
                      Text(
                        'No audio generated yet',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                      Text(
                        '00:00',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      onPressed: _showNoAudioMessage,
                      icon: Icon(
                        Icons.skip_previous_rounded,
                        color: palette.textSecondary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: _showNoAudioMessage,
                      icon: Icon(
                        Icons.replay_10_rounded,
                        color: palette.textSecondary,
                        size: 26,
                      ),
                    ),
                    Material(
                      color: palette.primaryButton,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: _showNoAudioMessage,
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 54,
                          height: 54,
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _showNoAudioMessage,
                      icon: Icon(
                        Icons.forward_10_rounded,
                        color: palette.textSecondary,
                        size: 26,
                      ),
                    ),
                    IconButton(
                      onPressed: _showNoAudioMessage,
                      icon: Icon(
                        Icons.skip_next_rounded,
                        color: palette.textSecondary,
                        size: 26,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                PlaybackSpeedSelector(
                  selectedSpeed: _selectedSpeed,
                  onSelected: (speed) {
                    setState(() {
                      _selectedSpeed = speed;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

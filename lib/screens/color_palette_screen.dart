import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';

class ColorPaletteScreen extends StatefulWidget {
  final ImageState? imageState;
  final List<Color> palette;
  final bool isPaletteLoading;
  final bool isLoadingImage;
  final VoidCallback onSelectImage;
  final VoidCallback onRefreshPalette;
  final VoidCallback onGoHome;

  const ColorPaletteScreen({
    super.key,
    required this.imageState,
    required this.palette,
    required this.isPaletteLoading,
    required this.isLoadingImage,
    required this.onSelectImage,
    required this.onRefreshPalette,
    required this.onGoHome,
  });

  @override
  State<ColorPaletteScreen> createState() =>
      _ColorPaletteScreenState();
}

class _ColorPaletteScreenState
    extends State<ColorPaletteScreen> {
  Set<int> _savedColors = {};
  bool _isSavingAll = false;
  int _savedLoadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedColors();
  }

  @override
  void didUpdateWidget(
    covariant ColorPaletteScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.palette != widget.palette ||
        oldWidget.imageState?.path !=
            widget.imageState?.path) {
      _loadSavedColors();
    }
  }

  Future<void> _loadSavedColors() async {
    final generation = ++_savedLoadGeneration;

    final colors =
        await ColorHistoryService.getSavedColors();

    if (!mounted ||
        generation != _savedLoadGeneration) {
      return;
    }

    setState(() {
      _savedColors = colors
          .map((color) => color.toARGB32())
          .toSet();
    });
  }

  Future<void> _toggleSavedColor(Color color) async {
    _savedLoadGeneration++;

    final argb = color.toARGB32();
    final isSaved = _savedColors.contains(argb);

    if (isSaved) {
      await ColorHistoryService.removeColor(color);
    } else {
      await ColorHistoryService.saveColor(color);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (isSaved) {
        _savedColors.remove(argb);
      } else {
        _savedColors.add(argb);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isSaved
              ? 'color removed from saved colors'
              : 'color saved',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveAllColors() async {
    if (widget.palette.isEmpty || _isSavingAll) {
      return;
    }

    setState(() {
      _isSavingAll = true;
    });

    _savedLoadGeneration++;

    final added = await ColorHistoryService.saveColors(
      widget.palette,
    );

    await _loadSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _isSavingAll = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? 'all palette colors are already saved'
              : '$added ${added == 1 ? 'color' : 'colors'} saved',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyColor(Color color) async {
    final value =
        SettingsService.instance.formatColor(color);

    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$value copied.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildPaletteTile(Color color) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value =
        SettingsService.instance.formatColor(color);
    final isSaved =
        _savedColors.contains(color.toARGB32());

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: scheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1.35,
            child: InkWell(
              onTap: () => _copyColor(color),
              child: Container(
                color: color,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              10,
              6,
              2,
              6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: value,
                    child: Text(
                      value,
                      style:
                          theme.textTheme.labelMedium,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isSaved
                      ? 'remove saved color'
                      : 'save color',
                  visualDensity:
                      VisualDensity.compact,
                  onPressed: () =>
                      _toggleSavedColor(color),
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required List<Widget> actions,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 64,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(
    BuildContext context, {
    required String message,
  }) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            message,
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.isLoadingImage) {
      return _buildLoadingState(
        context,
        message: 'loading image...',
      );
    }

    if (widget.imageState == null) {
      return _buildMessageState(
        context,
        icon: Icons.palette_outlined,
        title: 'No image selected',
        message:
            'open an image and f.Tintia will build a color palette from it.',
        actions: [
          FilledButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image),
            label: const Text('select image'),
          ),
          TextButton(
            onPressed: widget.onGoHome,
            child: const Text('go to home'),
          ),
        ],
      );
    }

    if (widget.isPaletteLoading) {
      return _buildLoadingState(
        context,
        message: 'building palette...',
      );
    }

    if (widget.palette.isEmpty) {
      return _buildMessageState(
        context,
        icon: Icons.colorize_outlined,
        title: 'No colors found',
        message:
            'we could not find a useful palette in this image. try another image or rebuild the palette.',
        actions: [
          FilledButton.icon(
            onPressed: widget.onRefreshPalette,
            icon: const Icon(Icons.refresh),
            label: const Text('rebuild palette'),
          ),
          TextButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image),
            label: const Text('pick another image'),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            'image palette',
                            style: theme
                                .textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.palette.length} dominant '
                            '${widget.palette.length == 1 ? 'color' : 'colors'} '
                            'found in this image. tap a color to copy it.',
                            style: theme
                                .textTheme.bodyMedium
                                ?.copyWith(
                              color: theme.colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'rebuild palette',
                      onPressed:
                          widget.onRefreshPalette,
                      icon: const Icon(
                        Icons.refresh,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width =
                        constraints.maxWidth;

                    int columns;

                    if (width >= 1000) {
                      columns = 6;
                    } else if (width >= 760) {
                      columns = 5;
                    } else if (width >= 560) {
                      columns = 4;
                    } else if (width >= 420) {
                      columns = 3;
                    } else {
                      columns = 2;
                    }

                    const spacing = 16.0;
                    final itemWidth =
                        (width -
                                spacing *
                                    (columns - 1)) /
                            columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: widget.palette
                          .map(
                            (color) => SizedBox(
                              width: itemWidth,
                              child: _buildPaletteTile(
                                color,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _isSavingAll
                        ? null
                        : _saveAllColors,
                    icon: const Icon(
                      Icons.bookmark_add_outlined,
                    ),
                    label: const Text('save all colors'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

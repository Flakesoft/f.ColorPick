import 'package:material_ui/material_ui.dart';

import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
  });

  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState
    extends State<SettingsScreen> {
  int _savedColorCount = 0;
  bool _isLoadingCount = true;

  @override
  void initState() {
    super.initState();
    _loadSavedColorCount();
  }

  Future<void> _loadSavedColorCount() async {
    final colors =
        await ColorHistoryService.getSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColorCount = colors.length;
      _isLoadingCount = false;
    });
  }

  Future<void> _clearSavedColors() async {
    if (_savedColorCount == 0) {
      return;
    }

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('clear saved colors?'),
          content: const Text(
            'all saved colors will be removed from this device.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(false),
              child: const Text('cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(true),
              child: const Text('clear'),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    await ColorHistoryService.clearColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColorCount = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('saved colors cleared.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          8,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        return Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildSectionCard(
                  title: 'appearance',
                  children: [
                    const ListTile(
                      contentPadding:
                          const EdgeInsets.all(0),
                      leading: const Icon(
                        Icons.brightness_6_outlined,
                      ),
                      title: const Text('theme'),
                      subtitle: const Text(
                        'choose how f.Tintia looks.',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ThemeMode.values
                            .map(
                              (mode) => ChoiceChip(
                                label: Text(
                                  _themeModeLabel(mode),
                                ),
                                selected: settings
                                        .themeMode ==
                                    mode,
                                onSelected: (_) =>
                                    settings
                                        .setThemeMode(
                                  mode,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding:
                          EdgeInsets.zero,
                      secondary: const Icon(
                        Icons.palette_outlined,
                      ),
                      title: const Text(
                        'dynamic color',
                      ),
                      subtitle: const Text(
                        'use wallpaper colors on Android 12 and newer.',
                      ),
                      value: settings.useDynamicColor,
                      onChanged: (value) {
                        settings.setUseDynamicColor(
                          value,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'colors',
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.copy_all_outlined,
                      ),
                      title: const Text(
                        'copy format',
                      ),
                      subtitle: const Text(
                        'format used when tapping colors in saved colors and palettes.',
                      ),
                      trailing:
                          DropdownButton<ColorFormat>(
                        value: settings.colorFormat,
                        underline:
                            const SizedBox.shrink(),
                        onChanged: (value) {
                          if (value != null) {
                            settings.setColorFormat(
                              value,
                            );
                          }
                        },
                        items: ColorFormat.values
                            .map(
                              (format) =>
                                  DropdownMenuItem(
                                value: format,
                                child: Text(
                                  format.label,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding:
                          EdgeInsets.zero,
                      secondary: const Icon(
                        Icons.auto_awesome_outlined,
                      ),
                      title: const Text(
                        'auto-save picked colors',
                      ),
                      subtitle: const Text(
                        'add every color you pick from an image to saved colors.',
                      ),
                      value:
                          settings.autoSaveColors,
                      onChanged: (value) {
                        settings.setAutoSaveColors(
                          value,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'data',
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.bookmark_border,
                      ),
                      title: const Text(
                        'saved colors',
                      ),
                      subtitle: Text(
                        _isLoadingCount
                            ? 'loading...'
                            : _savedColorCount == 1
                                ? '1 color saved on this device.'
                                : '$_savedColorCount colors saved on this device.',
                      ),
                      trailing: TextButton(
                        onPressed:
                            _savedColorCount == 0
                                ? null
                                : _clearSavedColors,
                        child: const Text('clear'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: 'about',
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.info_outline,
                      ),
                      title: const Text('f.Tintia'),
                      subtitle: const Text(
                        'picking colors just got better.',
                      ),
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'f.Tintia',
                          applicationLegalese:
                              '(c) Flakesoft 2026 • GNU GPL v3.0',
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

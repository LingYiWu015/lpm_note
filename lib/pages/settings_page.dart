import 'package:flutter/material.dart';
import '../data/note_repository.dart';
import '../services/model_downloader.dart';
import '../services/speech_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _noteCount = 0;
  bool _modelReady = false;
  bool _downloading = false;
  double _downloadProgress = 0;
  int _modelSize = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _checkModel();
  }

  Future<void> _loadStats() async {
    final repo = NoteRepository();
    final count = await repo.getCount();
    if (mounted) setState(() => _noteCount = count);
  }

  Future<void> _checkModel() async {
    final ready = await ModelDownloader.isModelReady();
    final size = ready ? await ModelDownloader.getModelSize() : 0;
    if (mounted) setState(() {
      _modelReady = ready;
      _modelSize = size;
    });
  }

  Future<void> _downloadModel() async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    try {
      await ModelDownloader.downloadModel(
        onProgress: (progress) {
          if (mounted) {
            setState(() => _downloadProgress = progress.fraction);
          }
        },
      );
      if (mounted) {
        // Refresh model size after successful download
        final size = await ModelDownloader.getModelSize();
        setState(() {
          _modelReady = true;
          _modelSize = size;
          _downloading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('语音模型下载完成'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final ready = await ModelDownloader.isModelReady();
        final size = ready ? await ModelDownloader.getModelSize() : 0;
        setState(() {
          _modelReady = ready;
          _modelSize = size;
          _downloading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('下载失败: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteModel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除语音模型？'),
        content: Text(
            '将从设备上移除语音识别模型（${ModelDownloader.formatSize(_modelSize)}），释放存储空间。可随时重新下载。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ModelDownloader.deleteModel();
    _checkModel();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('语音模型已删除'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清空所有记录？'),
        content: const Text('此操作不可撤销。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = NoteRepository();
    final all = await repo.getAll();
    for (final note in all) {
      await repo.delete(note.id);
    }
    _loadStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已清空所有记录'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // About
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: cs.primary),
              title: const Text('关于 LPM Note'),
              subtitle: const Text('v1.0.0 · 本地优先记忆助手'),
            ),
          ),
          const SizedBox(height: 8),

          // Voice engine section
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Icon(Icons.mic_outlined, color: cs.primary, size: 20),
                      const SizedBox(width: 8),
                      Text('语音引擎',
                          style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.download_outlined,
                      color: _modelReady ? cs.primary : cs.error),
                  title: Text(
                    _modelReady ? '本地模型已就绪' : '本地模型未下载',
                    style: TextStyle(
                      color: _modelReady ? cs.primary : cs.error,
                    ),
                  ),
                  subtitle: Text(
                    _modelReady
                        ? 'SenseVoice 离线识别 (约239MB)'
                        : '首次使用需下载，约239MB，建议在Wi-Fi下进行',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: _downloading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            value: _downloadProgress > 0
                                ? _downloadProgress
                                : null,
                          ),
                        )
                      : _modelReady
                          ? Icon(Icons.check_circle, color: cs.primary)
                          : FilledButton.tonalIcon(
                              onPressed: _downloadModel,
                              icon: const Icon(Icons.download, size: 18),
                              label: const Text('下载'),
                            ),
                ),
                if (_downloading && _downloadProgress > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(value: _downloadProgress),
                        const SizedBox(height: 4),
                        Text(
                          '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                // Future: engine selector
                ListTile(
                  leading: Icon(Icons.swap_horiz, color: cs.onSurfaceVariant),
                  title: const Text('离线引擎'),
                  subtitle: const Text('SenseVoice (Sherpa-ONNX)'),
                  trailing: Icon(Icons.check, color: cs.primary, size: 18),
                ),
                ListTile(
                  leading: Icon(Icons.cloud_outlined,
                      color: cs.onSurfaceVariant.withAlpha(100)),
                  title: Text('云服务引擎',
                      style: TextStyle(
                          color: cs.onSurfaceVariant.withAlpha(100))),
                  subtitle: Text('即将支持',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant.withAlpha(80))),
                  enabled: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Download management section
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Icon(Icons.download_for_offline_outlined,
                          color: cs.primary, size: 20),
                      const SizedBox(width: 8),
                      Text('下载内容管理',
                          style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
                ListTile(
                  leading: Icon(
                    _modelReady
                        ? Icons.voice_chat
                        : Icons.voice_chat_outlined,
                    color: _modelReady ? cs.primary : cs.onSurfaceVariant,
                  ),
                  title: Text(
                    _modelReady ? '语音识别模型' : '语音识别模型（未下载）',
                    style: TextStyle(
                      color: _modelReady
                          ? cs.onSurface
                          : cs.onSurfaceVariant,
                    ),
                  ),
                  subtitle: Text(
                    _modelReady
                        ? 'SenseVoice · ${ModelDownloader.formatSize(_modelSize)}'
                        : '约 239 MB',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: _modelReady
                      ? IconButton(
                          onPressed: () => _confirmDeleteModel(),
                          icon: Icon(Icons.delete_outline,
                              color: cs.error, size: 20),
                          tooltip: '删除模型',
                        )
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Data
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.storage_outlined, color: cs.primary),
                  title: const Text('数据存储'),
                  subtitle: Text('本地 SQLite · $_noteCount 条记录',
                      style: theme.textTheme.bodySmall),
                ),
                ListTile(
                  leading: Icon(Icons.delete_sweep_outlined, color: cs.error),
                  title: Text('清空所有记录',
                      style: TextStyle(color: cs.error)),
                  onTap: _deleteAll,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Refresh
          Center(
            child: TextButton.icon(
              onPressed: () {
                _loadStats();
                _checkModel();
              },
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('刷新'),
            ),
          ),
        ],
      ),
    );
  }
}

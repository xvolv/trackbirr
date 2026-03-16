import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../data/sms_parser.dart';
import '../../data/sms_service.dart';
import '../../data/transaction_repository.dart';

class SmsImportScreen extends StatefulWidget {
  const SmsImportScreen({super.key});

  @override
  State<SmsImportScreen> createState() => _SmsImportScreenState();
}

class _SmsImportScreenState extends State<SmsImportScreen> {
  final _repo = TransactionRepository.instance;

  List<ParsedSms> _parsed = [];
  List<String> _hashes = [];  // hash for each _parsed entry
  Set<int> _selected = {};
  bool _loading = true;
  String? _error;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _requestPermissionAndLoad();
  }

  Future<void> _requestPermissionAndLoad() async {
    try {
      final hasPermission = await SmsService.hasPermission();

      if (!hasPermission) {
        final granted = await SmsService.requestPermission();
        if (!granted) {
          if (!mounted) return;
          setState(() {
            _error = 'SMS permission denied. Please allow SMS access in Settings.';
            _loading = false;
          });
          return;
        }
      }

      await _loadSms();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error reading SMS: $e';
        _loading = false;
      });
    }
  }

  Future<void> _loadSms() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final messages = await SmsService.getSms();
      final importedHashes = await _repo.getImportedHashes();

      final parsed = <ParsedSms>[];
      final hashes = <String>[];

      for (final msg in messages) {
        if (msg.body.isEmpty) continue;

        // Generate hash and skip if already imported
        final hash = TransactionRepository.smsHash(msg.body, msg.date);
        if (importedHashes.contains(hash)) continue;

        final result = SmsParser.parse(msg.body, messageDate: msg.date);
        if (result != null) {
          parsed.add(result);
          hashes.add(hash);
        }
      }

      if (!mounted) return;
      setState(() {
        _parsed = parsed;
        _hashes = hashes;
        _selected = Set<int>.from(List.generate(parsed.length, (i) => i));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error parsing SMS: $e';
        _loading = false;
      });
    }
  }

  Future<void> _importSelected() async {
    if (_selected.isEmpty) return;

    setState(() => _importing = true);

    try {
      int count = 0;
      for (final index in _selected) {
        final sms = _parsed[index];
        await _repo.insert(sms.toTransaction());
        // Mark this SMS as imported so it won't show up next time
        await _repo.markSmsImported(_hashes[index]);
        count++;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported $count transaction${count == 1 ? '' : 's'}!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _dismissSms(int index) async {
    // Mark as imported so it won't show up again
    await _repo.markSmsImported(_hashes[index]);
    setState(() {
      _parsed.removeAt(index);
      _hashes.removeAt(index);
      // Rebuild selected indices (shift down any above removed index)
      _selected = _selected
          .where((i) => i != index)
          .map((i) => i > index ? i - 1 : i)
          .toSet();
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('SMS dismissed'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                     'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = date.hour == 0 ? 12 : (date.hour > 12 ? date.hour - 12 : date.hour);
    final m = date.minute.toString().padLeft(2, '0');
    final ampm = date.hour >= 12 ? 'PM' : 'AM';
    return '${months[date.month - 1]} ${date.day} • $h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                  Expanded(
                    child: Text(
                      'Import from SMS',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (_parsed.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          if (_selected.length == _parsed.length) {
                            _selected.clear();
                          } else {
                            _selected = Set<int>.from(
                              List.generate(_parsed.length, (i) => i),
                            );
                          }
                        });
                      },
                      child: Text(
                        _selected.length == _parsed.length ? 'None' : 'All',
                        style: const TextStyle(color: AppColors.primary),
                      ),
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ),
            ),

            // Info chip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Detected transactions from Telebirr & CBE messages',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Body
            Expanded(
              child: _loading
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Scanning SMS messages...'),
                        ],
                      ),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.sms_failed_outlined,
                                    size: 48, color: AppColors.error),
                                const SizedBox(height: 16),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _requestPermissionAndLoad,
                                  child: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _parsed.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.sms_outlined,
                                        size: 48, color: AppColors.textTertiary),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No bank transaction SMS found',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Supports Telebirr & CBE messages',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: AppColors.textTertiary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: _parsed.length,
                              itemBuilder: (context, index) {
                                final sms = _parsed[index];
                                final isSelected = _selected.contains(index);
                                final isIncome = sms.type == 'income';

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      setState(() {
                                        if (isSelected) {
                                          _selected.remove(index);
                                        } else {
                                          _selected.add(index);
                                        }
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardTheme.color,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : Theme.of(context).dividerColor,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              color: sms.bank == 'Telebirr'
                                                  ? const Color(0xFFE3F2FD)
                                                  : const Color(0xFFFFF3E0),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              SmsParser.iconForBank(sms.bank),
                                              size: 22,
                                              color: sms.bank == 'Telebirr'
                                                  ? const Color(0xFF1565C0)
                                                  : const Color(0xFFE65100),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  sms.note,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 14,
                                                      ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  '${sms.bank} • ${_formatDate(sms.date)}',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                        color: AppColors.textTertiary,
                                                        fontSize: 12,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '${isIncome ? '+' : '-'}ETB ${sms.amount.toStringAsFixed(2)}',
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                      fontWeight: FontWeight.w800,
                                                      color: isIncome
                                                          ? AppColors.success
                                                          : AppColors.error,
                                                      fontSize: 14,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    isSelected
                                                        ? Icons.check_circle
                                                        : Icons.circle_outlined,
                                                    size: 22,
                                                    color: isSelected
                                                        ? AppColors.primary
                                                        : AppColors.textTertiary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  GestureDetector(
                                                    onTap: () => _dismissSms(index),
                                                    child: Container(
                                                      width: 26,
                                                      height: 26,
                                                      decoration: BoxDecoration(
                                                        color: AppColors.error.withValues(alpha: 0.1),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(
                                                        Icons.close_rounded,
                                                        size: 16,
                                                        color: AppColors.error,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),

      // Import button
      bottomNavigationBar: _parsed.isNotEmpty
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _importing || _selected.isEmpty ? null : _importSelected,
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: _selected.isEmpty
                          ? null
                          : const LinearGradient(
                              colors: [AppColors.primary, AppColors.primary2],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                      color: _selected.isEmpty ? Colors.grey.shade300 : null,
                      boxShadow: _selected.isEmpty
                          ? null
                          : const [
                              BoxShadow(
                                color: Color(0x4D6C63FF),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                    ),
                    alignment: Alignment.center,
                    child: _importing
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5),
                          )
                        : Text(
                            'Import ${_selected.length} Transaction${_selected.length == 1 ? '' : 's'}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
                          ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

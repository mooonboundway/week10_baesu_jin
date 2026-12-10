import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BaesuJinApp());
}

String _two(int n) => n.toString().padLeft(2, '0');

String _hm(int minutes) => '${minutes ~/ 60}시간 ${minutes % 60}분';

String _hms(Duration d) {
  final total = d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  return '${_two(h)}:${_two(m)}:${_two(s)}';
}

String _formatDate(DateTime d) {
  return '${d.year}-${_two(d.month)}-${_two(d.day)} ${_two(d.hour)}:${_two(d.minute)}';
}

class SavedInput {
  final DateTime deadline;
  final int lifeMinutes;
  final int studyMinutes;
  final String grade;
  final DateTime savedAt;

  const SavedInput({
    required this.deadline,
    required this.lifeMinutes,
    required this.studyMinutes,
    required this.grade,
    required this.savedAt,
  });
}

class BaesuJinApp extends StatelessWidget {
  const BaesuJinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '배수의 진',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const InputScreen(),
    );
  }
}

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  DateTime? _deadline;
  String? _grade;
  final _lifeHourController = TextEditingController();
  final _lifeMinuteController = TextEditingController();
  final _studyHourController = TextEditingController();
  final _studyMinuteController = TextEditingController();

  static const List<String> _grades = [
    'A+',
    'A',
    'B+',
    'B',
    'C+',
    'C',
    'D+',
    'D',
    'F',
  ];

  @override
  void dispose() {
    _lifeHourController.dispose();
    _lifeMinuteController.dispose();
    _studyHourController.dispose();
    _studyMinuteController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  int? _toInt(String text) {
    final t = text.trim();
    if (t.isEmpty) return 0;
    return int.tryParse(t);
  }

  bool _bothEmpty(TextEditingController a, TextEditingController b) {
    return a.text.trim().isEmpty && b.text.trim().isEmpty;
  }

  void _save() {
    final now = DateTime.now();
    final deadline = _deadline;

    if (deadline == null) {
      _showMessage('마감 시각을 선택하세요.');
      return;
    }
    if (!deadline.isAfter(now)) {
      _showMessage('마감 시각은 지금보다 뒤여야 합니다.');
      return;
    }

    final lifeHour = _toInt(_lifeHourController.text);
    final lifeMinute = _toInt(_lifeMinuteController.text);
    final studyHour = _toInt(_studyHourController.text);
    final studyMinute = _toInt(_studyMinuteController.text);
    if (lifeHour == null ||
        lifeMinute == null ||
        studyHour == null ||
        studyMinute == null) {
      _showMessage('시간과 분에는 숫자만 입력하세요.');
      return;
    }

    if (_bothEmpty(_lifeHourController, _lifeMinuteController)) {
      _showMessage('필수 생활 시간을 입력하세요.');
      return;
    }
    if (lifeHour < 0 || lifeMinute < 0) {
      _showMessage('필수 생활 시간은 음수일 수 없습니다.');
      return;
    }
    final lifeTotal = lifeHour * 60 + lifeMinute;

    final studyTotal = studyHour * 60 + studyMinute;
    if (studyHour < 0 || studyMinute < 0 || studyTotal <= 0) {
      _showMessage('필요한 공부 시간은 0보다 커야 합니다.');
      return;
    }

    final grade = _grade;
    if (grade == null) {
      _showMessage('마감 성적 기준을 선택하세요.');
      return;
    }

    final saved = SavedInput(
      deadline: deadline,
      lifeMinutes: lifeTotal,
      studyMinutes: studyTotal,
      grade: grade,
      savedAt: now,
    );
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => TimerScreen(data: saved)));
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  Widget _numberField(TextEditingController controller, String unit) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      decoration: InputDecoration(
        labelText: unit,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _hourMinuteRow(
    TextEditingController hourController,
    TextEditingController minuteController,
  ) {
    return Row(
      children: [
        Expanded(child: _numberField(hourController, '시간')),
        const SizedBox(width: 12),
        Expanded(child: _minuteField(minuteController)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('배수의 진 · 입력')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('마감 시각'),
            OutlinedButton(
              onPressed: _pickDeadline,
              child: Text(
                _deadline == null ? '날짜·시각 선택' : _formatDate(_deadline!),
              ),
            ),
            _label('필수 생활 시간'),
            _hourMinuteRow(_lifeHourController, _lifeMinuteController),
            _label('필요한 공부 시간'),
            _hourMinuteRow(_studyHourController, _studyMinuteController),
            _label('마감 성적 기준'),
            DropdownButton<String>(
              isExpanded: true,
              value: _grade,
              hint: const Text('선택하세요'),
              items: _grades
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _grade = value;
                });
              },
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('저장')),
          ],
        ),
      ),
    );
  }
}

enum Mode { life, study, play }

Duration _atLeastZero(Duration d) => d < Duration.zero ? Duration.zero : d;

/// 놀 시간 종료 시 앱 밖 알림을 3분 간격으로 최대 5회 예약·취소하는 도우미.
class _PlayEndNotifier {
  _PlayEndNotifier._();

  static final _PlayEndNotifier instance = _PlayEndNotifier._();

  static const int _baseNotificationId = 1;
  static const int repeatCount = 5;
  static const Duration repeatInterval = Duration(minutes: 3);
  static const String _channelId = 'play_end_alert';
  static const String _channelName = '놀 시간 종료 알림';
  static const String _channelDescription = '남은 놀 시간이 끝났을 때 3분 간격으로 최대 5회 알려 줍니다.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _tzInitialized = false;
  bool _pluginInitialized = false;

  Future<void> _ensureInitialized() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    if (_pluginInitialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    final ok = await _plugin.initialize(settings: settings);
    _pluginInitialized = ok ?? true;
  }

  /// 알림 표시 권한을 확인하고, 없으면 요청한다.
  Future<bool> ensureNotificationPermission() async {
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    final enabled = await android.areNotificationsEnabled();
    if (enabled == true) return true;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<void> scheduleRepeated({
    required DateTime firstAt,
    required String grade,
  }) async {
    await _ensureInitialized();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    for (var i = 0; i < repeatCount; i++) {
      final scheduledAt = firstAt.add(repeatInterval * i);
      await _plugin.zonedSchedule(
        id: _baseNotificationId + i,
        title: '놀 시간이 끝났습니다',
        body: '학점 $grade를 지키려면 지금 공부해야 합니다.',
        scheduledDate: tz.TZDateTime.from(scheduledAt, tz.UTC),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  Future<void> cancel() async {
    try {
      await _ensureInitialized();
      for (var i = 0; i < repeatCount; i++) {
        await _plugin.cancel(id: _baseNotificationId + i);
      }
    } catch (_) {
      // 이미 취소되었거나 초기화 전 상태여도 타이머 동작을 막지 않는다.
    }
  }
}

class TimerScreen extends StatefulWidget {
  final SavedInput data;

  const TimerScreen({super.key, required this.data});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  Mode _mode = Mode.life;
  Duration _lifeUsed = Duration.zero;
  Duration _studyUsed = Duration.zero;
  Duration _playUsed = Duration.zero;
  late DateTime _segmentStart;
  DateTime _now = DateTime.now();
  Timer? _ticker;
  int _scheduleToken = 0;

  @override
  void initState() {
    super.initState();
    _segmentStart = widget.data.savedAt;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _scheduleToken++;
    _ticker?.cancel();
    unawaited(_PlayEndNotifier.instance.cancel());
    super.dispose();
  }

  Duration _usedAt(Mode m, DateTime at) {
    final base = switch (m) {
      Mode.life => _lifeUsed,
      Mode.study => _studyUsed,
      Mode.play => _playUsed,
    };
    if (_mode != m) return base;
    return base + _atLeastZero(at.difference(_segmentStart));
  }

  Duration _remainingPlayAt(DateTime at) {
    final data = widget.data;
    final lifeLeft = _atLeastZero(
      Duration(minutes: data.lifeMinutes) - _usedAt(Mode.life, at),
    );
    final studyLeft = _atLeastZero(
      Duration(minutes: data.studyMinutes) - _usedAt(Mode.study, at),
    );
    final untilDeadline = _atLeastZero(data.deadline.difference(at));
    return _atLeastZero(untilDeadline - lifeLeft - studyLeft);
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _schedulePlayEnd(int token) async {
    try {
      final allowed = await _PlayEndNotifier.instance
          .ensureNotificationPermission();
      if (!mounted || token != _scheduleToken || _mode != Mode.play) return;
      if (!allowed) {
        _showMessage('알림 권한이 거부되어 놀 시간 종료 알림을 예약할 수 없습니다.');
        return;
      }

      // 권한 요청 대기 중 시간이 흘렀을 수 있으므로 현재 시점 기준으로 다시 계산한다.
      final now = DateTime.now();
      final remaining = _remainingPlayAt(now);
      if (remaining <= Duration.zero) {
        _showMessage('남은 놀 시간이 이미 없습니다.');
        return;
      }
      final delay = remaining < const Duration(seconds: 1)
          ? const Duration(seconds: 1)
          : remaining;
      await _PlayEndNotifier.instance.scheduleRepeated(
        firstAt: now.add(delay),
        grade: widget.data.grade,
      );
      if (token != _scheduleToken) {
        await _PlayEndNotifier.instance.cancel();
      }
    } catch (_) {
      if (!mounted || token != _scheduleToken) return;
      _showMessage('놀 시간 종료 알림을 예약하지 못했습니다.');
    }
  }

  String _modeName(Mode m) {
    return switch (m) {
      Mode.life => '휴식/생활',
      Mode.study => '공부',
      Mode.play => '놀기',
    };
  }

  void _switchTo(Mode target) {
    final now = DateTime.now();
    final elapsed = _atLeastZero(now.difference(_segmentStart));
    final nextMode = (_mode == target) ? Mode.life : target;
    final token = ++_scheduleToken;

    setState(() {
      switch (_mode) {
        case Mode.life:
          _lifeUsed += elapsed;
        case Mode.study:
          _studyUsed += elapsed;
        case Mode.play:
          _playUsed += elapsed;
      }
      _segmentStart = now;
      _now = now;
      _mode = nextMode;
    });

    if (nextMode == Mode.play) {
      if (_remainingPlayAt(now) <= Duration.zero) {
        unawaited(_PlayEndNotifier.instance.cancel());
        _showMessage('남은 놀 시간이 이미 없습니다.');
      } else {
        unawaited(_schedulePlayEnd(token));
      }
    } else {
      unawaited(_PlayEndNotifier.instance.cancel());
    }
  }

  static const Color _studyColor = Color(0xFF2563EB);
  static const Color _playColor = Color(0xFFFF8A3D);
  static const Color _lifeColor = Color(0xFF00BFA5);
  static const Color _warnColor = Color(0xFFE5173F);
  static const Color _inkColor = Color(0xFF14151F);
  static const Color _subColor = Color(0xFF4A4D5E);

  Widget _line(String text, {Color color = _inkColor, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _card({
    required Color bg,
    required Color border,
    required bool active,
    required Color heading,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: active ? 3 : 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: heading,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: bg, foregroundColor: fg),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final lifeBudget = Duration(minutes: data.lifeMinutes);
    final studyBudget = Duration(minutes: data.studyMinutes);

    final lifeUsed = _usedAt(Mode.life, _now);
    final studyUsed = _usedAt(Mode.study, _now);
    final playUsed = _usedAt(Mode.play, _now);
    final lifeLeft = _atLeastZero(lifeBudget - lifeUsed);
    final studyLeft = _atLeastZero(studyBudget - studyUsed);
    final lifeOver = _atLeastZero(lifeUsed - lifeBudget);
    final studyOver = _atLeastZero(studyUsed - studyBudget);
    final untilDeadline = _atLeastZero(data.deadline.difference(_now));
    final remainingPlay = _atLeastZero(untilDeadline - lifeLeft - studyLeft);
    final noPlay = remainingPlay <= Duration.zero;

    final (chipBg, chipFg) = switch (_mode) {
      Mode.life => (const Color(0xFFC9F4EA), const Color(0xFF00574B)),
      Mode.study => (const Color(0xFFD6E4FF), const Color(0xFF14399E)),
      Mode.play => (const Color(0xFFFFE0CC), const Color(0xFF9A3D00)),
    };

    final warnings = <String>[
      if (lifeOver > Duration.zero) '필수 생활 시간을 ${_hms(lifeOver)} 넘겼습니다.',
      if (noPlay) '놀 시간이 없습니다. 학점 ${data.grade}를 지키려면 지금 공부해야 합니다.',
    ];

    final start = data.savedAt;
    final startTime =
        '${_two(start.hour)}:${_two(start.minute)}:${_two(start.second)}';
    const small = TextStyle(color: _subColor, fontSize: 13);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FF),
      appBar: AppBar(title: const Text('배수의 진 · 타이머')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '남은 놀 시간',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              _hms(remainingPlay),
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.bold,
                color: _inkColor,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text('마감까지 남은 시간: ${_hms(untilDeadline)}')),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '현재: ${_modeName(_mode)}',
                    style: TextStyle(
                      color: chipFg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _warnColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  warnings.join('\n'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _card(
                      bg: const Color(0xFFE3ECFF),
                      border: _mode == Mode.study
                          ? _studyColor
                          : const Color(0xFFC6D6F8),
                      active: _mode == Mode.study,
                      heading: const Color(0xFF14399E),
                      title: '공부',
                      children: [
                        _line('쌓인 시간 ${_hms(studyUsed)}'),
                        _line('남은 시간 ${_hms(studyLeft)}'),
                        if (studyOver > Duration.zero)
                          _line(
                            '초과 공부 ${_hms(studyOver)}',
                            color: const Color(0xFF14399E),
                            bold: true,
                          ),
                        const SizedBox(height: 12),
                        _modeButton(
                          label: _mode == Mode.study ? '공부 끝내기' : '공부 시작',
                          bg: _studyColor,
                          fg: Colors.white,
                          onPressed: () => _switchTo(Mode.study),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _card(
                      bg: const Color(0xFFFFEBDD),
                      border: _mode == Mode.play
                          ? _playColor
                          : const Color(0xFFF9D9C0),
                      active: _mode == Mode.play,
                      heading: const Color(0xFF9A3D00),
                      title: '놀기',
                      children: [
                        _line('논 시간 ${_hms(playUsed)}'),
                        const SizedBox(height: 12),
                        _modeButton(
                          label: _mode == Mode.play ? '놀기 끝내기' : '놀기 시작',
                          bg: _playColor,
                          fg: _inkColor,
                          onPressed: () => _switchTo(Mode.play),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              bg: const Color(0xFFDDF7F1),
              border: _mode == Mode.life ? _lifeColor : const Color(0xFFB5E8DC),
              active: _mode == Mode.life,
              heading: const Color(0xFF00574B),
              title: '휴식/생활 (기본)',
              children: [
                _line('쓴 시간 ${_hms(lifeUsed)}'),
                _line('남은 시간 ${_hms(lifeLeft)}'),
                if (lifeOver > Duration.zero)
                  _line(
                    '초과 ${_hms(lifeOver)}',
                    color: const Color(0xFFC8102E),
                    bold: true,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('입력한 값', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('측정 시작 시각: $startTime', style: small),
            Text('마감 시각: ${_formatDate(data.deadline)}', style: small),
            Text('필수 생활 시간: ${_hm(data.lifeMinutes)}', style: small),
            Text('필요한 공부 시간: ${_hm(data.studyMinutes)}', style: small),
            Text('마감 성적 기준: ${data.grade}', style: small),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                _scheduleToken++;
                unawaited(_PlayEndNotifier.instance.cancel());
                Navigator.of(context).pop();
              },
              child: const Text('다시 입력'),
            ),
          ],
        ),
      ),
    );
  }
}

class MinuteRangeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final n = int.tryParse(newValue.text);
    if (n == null || n > 59) return oldValue;
    return newValue;
  }
}

Widget _minuteField(TextEditingController controller) {
  return TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
      MinuteRangeFormatter(),
    ],
    decoration: const InputDecoration(
      labelText: '분 (0~59)',
      border: OutlineInputBorder(),
    ),
  );
}

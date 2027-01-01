import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../game/driving_screen.dart';
import '../game/run_config.dart';
import '../game/run_state.dart';
import '../model/run_result.dart';
import '../player_data/player_settings.dart';

class HillClimbeApp extends StatefulWidget {
  const HillClimbeApp({super.key, this.language = GameLanguage.persian});

  final GameLanguage language;

  @override
  State<HillClimbeApp> createState() => _HillClimbeAppState();
}

class _HillClimbeAppState extends State<HillClimbeApp> {
  final DrivingController _drivingController = DrivingController();
  int _coinBalance = 0;
  RunResult? _finishedResult;
  RunEndReason? _finishedReason;

  late final RunConfig _runConfig = RunConfig.starter(
    initialCoinBalance: _coinBalance,
    onCoinCollected: (value) {
      _coinBalance += value;
    },
    onRunFinished: (result, reason) {
      if (!mounted) {
        return;
      }
      setState(() {
        _finishedResult = result;
        _finishedReason = reason;
      });
    },
  );

  void _restartRun() {
    setState(() {
      _finishedResult = null;
      _finishedReason = null;
    });
    _drivingController.restart();
  }

  @override
  Widget build(BuildContext context) {
    final isPersian = widget.language == GameLanguage.persian;

    return MaterialApp(
      title: 'Hill Climbe',
      debugShowCheckedModeBanner: false,
      locale: Locale(widget.language.code),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
      ),
      home: Stack(
        children: [
          DrivingScreen(config: _runConfig, controller: _drivingController),
          if (_finishedResult case final result?)
            _AppRunResultOverlay(
              result: result,
              reason: _finishedReason,
              coinBalance: _coinBalance,
              isPersian: isPersian,
              onRestart: _restartRun,
            ),
        ],
      ),
    );
  }
}

class _AppRunResultOverlay extends StatelessWidget {
  const _AppRunResultOverlay({
    required this.result,
    required this.reason,
    required this.coinBalance,
    required this.isPersian,
    required this.onRestart,
  });

  final RunResult result;
  final RunEndReason? reason;
  final int coinBalance;
  final bool isPersian;
  final VoidCallback onRestart;

  static const Color _inkColor = Color(0xFF1B2A33);
  static const Color _creamColor = Color(0xFFFFF4DA);

  String get _title => switch ((reason, isPersian)) {
    (RunEndReason.rollover, true) => 'اوه! ماشین چپ شد!',
    (RunEndReason.rollover, false) => 'Rolled over!',
    (RunEndReason.outOfFuel, true) => 'باک خالی شد!',
    (RunEndReason.outOfFuel, false) => 'Out of fuel!',
    (RunEndReason.fellOffTrack, true) => 'ماشین از مسیر افتاد!',
    (RunEndReason.fellOffTrack, false) => 'Fell off the track!',
    (null, true) => 'دور تموم شد!',
    (null, false) => 'Run finished!',
  };

  String get _subtitle => switch ((reason, isPersian)) {
    (RunEndReason.rollover, true) =>
      'دفعه بعد تو هوا بیشتر حواست به تعادل باشه!',
    (RunEndReason.rollover, false) =>
      'Keep an eye on your pitch in midair next time!',
    (RunEndReason.fellOffTrack, true) => 'برای عبور از پل سرعتت رو کنترل کن.',
    (RunEndReason.fellOffTrack, false) =>
      'Control your speed when crossing bridges.',
    (RunEndReason.outOfFuel, true) =>
      'کم مونده بود به گالن بعدی برسی، دوباره امتحان کن!',
    (RunEndReason.outOfFuel, false) =>
      'Almost made it to the next fuel can — try again!',
    (null, true) => 'آماده‌ای رکوردت رو بزنی؟',
    (null, false) => 'Ready to beat your distance?',
  };

  @override
  Widget build(BuildContext context) {
    final distanceText = isPersian
        ? 'مسافت این دور: ${result.distanceMeters.floor()} متر'
        : 'Distance: ${result.distanceMeters.floor()} m';
    final coinsText = isPersian
        ? 'سکهٔ شکارشده: ${result.coinsEarned}   •   موجودی کل: $coinBalance'
        : 'Run coins: ${result.coinsEarned}   •   Balance: $coinBalance';
    final restartLabel = isPersian ? 'دوباره بریم!' : 'Drive again';

    return Material(
      type: MaterialType.transparency,
      child: ColoredBox(
        color: const Color(0xB8101B22),
        child: Center(
          child: Container(
            width: 390,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: _creamColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _inkColor, width: 3.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _title,
                  style: const TextStyle(
                    color: _inkColor,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _inkColor.withValues(alpha: 0.78),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  distanceText,
                  style: const TextStyle(
                    color: _inkColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  coinsText,
                  style: const TextStyle(color: _inkColor, fontSize: 14.5),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('result_restart_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF2FA14B),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onRestart,
                    child: Text(restartLabel),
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

// App lock: a 4-digit code asked when the app is opened, and again when it
// comes back after more than [AppLock.grace] in the background.
//
// Only a salted, stretched hash of the code is stored. This keeps other
// people out of the app on an unlocked phone; it does not encrypt the data.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';

enum LockStatus { loading, create, locked, unlocked }

class AppLock extends ChangeNotifier {
  static const codeLength = 4;
  static const grace = Duration(seconds: 60);
  static const maxTries = 5;
  static const penalty = Duration(seconds: 30);
  static const _saltKey = 'lock_salt', _hashKey = 'lock_hash';

  LockStatus status = LockStatus.loading;
  String? _salt, _hash;
  DateTime? _backgroundSince;
  int _fails = 0;
  DateTime? blockedUntil;

  /// Bumped when all data is erased, so the screens reload.
  int generation = 0;

  bool get unlocked => status == LockStatus.unlocked;
  bool get hasCode => _hash != null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _salt = prefs.getString(_saltKey);
    _hash = prefs.getString(_hashKey);
    status = _hash == null ? LockStatus.create : LockStatus.locked;
    notifyListeners();
  }

  static String derive(String code, String salt) {
    List<int> bytes = utf8.encode('$salt:$code');
    for (var i = 0; i < 20000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64.encode(bytes);
  }

  Future<void> setCode(String code) async {
    final rnd = Random.secure();
    final salt = base64.encode(List.generate(16, (_) => rnd.nextInt(256)));
    final hash = derive(code, salt);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_saltKey, salt);
    await prefs.setString(_hashKey, hash);
    _salt = salt;
    _hash = hash;
    _fails = 0;
    status = LockStatus.unlocked;
    notifyListeners();
  }

  bool get isBlocked =>
      blockedUntil != null && DateTime.now().isBefore(blockedUntil!);

  /// Checks [code]; unlocks on success. Too many misses block for a while.
  bool tryUnlock(String code) {
    if (isBlocked || _hash == null) return false;
    if (derive(code, _salt!) == _hash) {
      _fails = 0;
      blockedUntil = null;
      status = LockStatus.unlocked;
      notifyListeners();
      return true;
    }
    if (++_fails >= maxTries) {
      _fails = 0;
      blockedUntil = DateTime.now().add(penalty);
    }
    notifyListeners();
    return false;
  }

  bool matches(String code) => _hash != null && derive(code, _salt!) == _hash;

  void lockNow() {
    if (_hash == null) return;
    status = LockStatus.locked;
    notifyListeners();
  }

  void wentToBackground() => _backgroundSince ??= DateTime.now();

  void cameBack() {
    final since = _backgroundSince;
    _backgroundSince = null;
    if (since != null && unlocked && DateTime.now().difference(since) > grace) {
      lockNow();
    }
  }

  /// Forgotten code: erase everything and start over.
  Future<void> eraseAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _salt = _hash = null;
    _fails = 0;
    blockedUntil = null;
    generation++;
    status = LockStatus.create;
    notifyListeners();
  }
}

class AppLockScope extends InheritedNotifier<AppLock> {
  const AppLockScope({super.key, required AppLock lock, required super.child})
    : super(notifier: lock);

  static AppLock of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLockScope>()!.notifier!;
}

// ---------------------------------------------------------------- screens

/// Full-screen gate shown over the app while it is locked or has no code.
class LockScreen extends StatefulWidget {
  final AppLock lock;
  const LockScreen({super.key, required this.lock});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String? _first; // creating: the code typed the first time
  String? _message;
  Timer? _ticker;

  AppLock get lock => widget.lock;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startBlockTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!lock.isBlocked) {
        t.cancel();
        _message = null;
      }
      if (mounted) setState(() {});
    });
  }

  Future<bool> _submit(String code) async {
    if (lock.status == LockStatus.create) {
      if (_first == null) {
        setState(() {
          _first = code;
          _message = null;
        });
        return true;
      }
      if (code == _first) {
        await lock.setCode(code);
        return true;
      }
      setState(() {
        _first = null;
        _message = "Codes didn't match. Try again.";
      });
      return false;
    }
    final ok = lock.tryUnlock(code);
    if (!ok) {
      setState(() => _message = lock.isBlocked ? null : 'Wrong code');
      if (lock.isBlocked) _startBlockTicker();
    }
    return ok;
  }

  Future<void> _forgot() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Forgot your code?')),
        content: Text(
          ctx.tr(
            'The only way back in is to erase all PersoTrain data on this '
            'phone: your weights, settings and the code. This cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('Erase everything')),
          ),
        ],
      ),
    );
    if (yes == true) {
      setState(() {
        _first = null;
        _message = null;
      });
      await lock.eraseAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = lock.status == LockStatus.create;
    final blocked = lock.isBlocked;
    final title = context.tr(
      creating
          ? (_first == null ? 'Create an unlock code' : 'Enter it again')
          : 'Enter your code',
    );
    final subtitle = creating
        ? context.tr(
            'Your weight is private. You will need this code to open '
            'PersoTrain.',
          )
        : null;
    final message = blocked
        ? context.tr('Too many tries. Wait {n} s.', {
            'n': lock.blockedUntil!.difference(DateTime.now()).inSeconds + 1,
          })
        : (_message == null ? null : context.tr(_message!));

    return CodePad(
      key: ValueKey((creating, _first)),
      title: title,
      subtitle: subtitle,
      message: message,
      enabled: !blocked && lock.status != LockStatus.loading,
      onSubmit: _submit,
      footer: creating
          ? null
          : TextButton(
              onPressed: _forgot,
              child: Text(context.tr('Forgot code?')),
            ),
    );
  }
}

/// Change the code: current code, then the new one twice.
class ChangeCodePage extends StatefulWidget {
  const ChangeCodePage({super.key});

  @override
  State<ChangeCodePage> createState() => _ChangeCodePageState();
}

class _ChangeCodePageState extends State<ChangeCodePage> {
  int _step = 0; // 0 current, 1 new, 2 confirm
  String? _new;
  String? _message;

  Future<bool> _submit(String code) async {
    final lock = AppLockScope.of(context);
    switch (_step) {
      case 0:
        if (!lock.matches(code)) {
          setState(() => _message = 'Wrong code');
          return false;
        }
        setState(() {
          _step = 1;
          _message = null;
        });
      case 1:
        setState(() {
          _new = code;
          _step = 2;
        });
      default:
        if (code != _new) {
          setState(() {
            _step = 1;
            _message = "Codes didn't match. Try again.";
          });
          return false;
        }
        await lock.setCode(code);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('Unlock code changed'))),
          );
          Navigator.pop(context);
        }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Change code'))),
      body: CodePad(
        key: ValueKey(_step),
        title: context.tr(
          const [
            'Enter your current code',
            'Enter a new code',
            'Enter it again',
          ][_step],
        ),
        message: _message == null ? null : context.tr(_message!),
        onSubmit: _submit,
      ),
    );
  }
}

/// Dots plus a numeric keypad. Calls [onSubmit] once [AppLock.codeLength]
/// digits are typed; a `false` result shakes the dots and clears them.
class CodePad extends StatefulWidget {
  final String title;
  final String? subtitle, message;
  final bool enabled;
  final Future<bool> Function(String code) onSubmit;
  final Widget? footer;

  const CodePad({
    super.key,
    required this.title,
    this.subtitle,
    this.message,
    this.enabled = true,
    required this.onSubmit,
    this.footer,
  });

  @override
  State<CodePad> createState() => _CodePadState();
}

class _CodePadState extends State<CodePad> with SingleTickerProviderStateMixin {
  String _code = '';
  bool _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _press(String d) async {
    if (!widget.enabled || _busy || _code.length >= AppLock.codeLength) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _code += d);
    if (_code.length < AppLock.codeLength) return;
    _busy = true;
    // Let the last dot fill in before checking.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final ok = await widget.onSubmit(_code);
    _busy = false;
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      _shake.forward(from: 0);
    }
    setState(() => _code = '');
  }

  void _back() {
    if (_code.isEmpty || _busy) return;
    setState(() => _code = _code.substring(0, _code.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    Widget key(String d) => _Key(
      onTap: widget.enabled ? () => _press(d) : null,
      child: Text(d, style: t.headlineMedium),
    );

    return Material(
      color: scheme.surface,
      child: SafeArea(
        // Fills the screen on phones; scrolls when there is not enough room
        // (landscape, very large text).
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(child: _content(context, key)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Widget Function(String) key) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.lock_outline, size: 40, color: scheme.onSurface),
          const SizedBox(height: 16),
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (widget.subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.subtitle!,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.translate(
              offset: Offset(sin(_shake.value * pi * 6) * 12, 0),
              child: child,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < AppLock.codeLength; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _code.length
                          ? scheme.onSurface
                          : Colors.transparent,
                      border: Border.all(color: scheme.onSurface, width: 2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 24,
            child: Text(
              widget.message ?? '',
              style: t.bodyMedium?.copyWith(color: scheme.error),
            ),
          ),
          const Spacer(),
          // A keypad reads 1-2-3 left to right in Arabic too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [for (final d in row) key(d)],
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const SizedBox(width: 76),
                    key('0'),
                    _Key(
                      onTap: _code.isEmpty ? null : _back,
                      tooltip: context.tr('Delete'),
                      child: const Icon(Icons.backspace_outlined),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 48, child: widget.footer),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;
  const _Key({required this.child, this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final btn = Padding(
      padding: const EdgeInsets.all(6),
      child: SizedBox.square(
        dimension: 64,
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../../app/theme/app_colors.dart';
import '../../data/settings_repository.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen>
    with SingleTickerProviderStateMixin {
  final _settings = SettingsRepository.instance;
  final _auth = LocalAuthentication();

  bool _isSetup = false;
  bool _loading = true;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;

  String _pin = '';
  String _confirmPin = '';
  bool _confirming = false;
  String _error = '';

  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _init();
  }

  Future<void> _init() async {
    final hasPin = await _settings.hasPin();
    final biometricEnabled = await _settings.getBiometricEnabled();

    bool biometricAvailable = false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      biometricAvailable = canCheck || isSupported;
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isSetup = !hasPin;
      _biometricAvailable = biometricAvailable;
      _biometricEnabled = biometricEnabled;
      _loading = false;
    });

    if (!_isSetup && biometricAvailable && biometricEnabled) {
      _tryBiometric();
    }
  }

  String _hashPin(String pin) {
    return sha256.convert(utf8.encode('money_app_$pin')).toString();
  }

  void _onDigit(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _error = '';
    });

    if (_pin.length == 4) {
      Future.delayed(const Duration(milliseconds: 150), _onPinComplete);
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = '';
    });
  }

  void _shake() {
    _shakeController.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  Future<void> _onPinComplete() async {
    if (_isSetup) {
      if (!_confirming) {
        setState(() {
          _confirmPin = _pin;
          _pin = '';
          _confirming = true;
        });
      } else {
        if (_pin == _confirmPin) {
          await _settings.setPinHash(_hashPin(_pin));
          if (_biometricAvailable) {
            await _askEnableBiometric();
          }
          if (!mounted) return;
          _unlock();
        } else {
          _shake();
          setState(() {
            _error = 'PINs don\'t match. Try again.';
            _pin = '';
            _confirmPin = '';
            _confirming = false;
          });
        }
      }
    } else {
      final savedHash = await _settings.getPinHash();
      if (_hashPin(_pin) == savedHash) {
        _unlock();
      } else {
        _shake();
        setState(() {
          _error = 'Wrong PIN. Try again.';
          _pin = '';
        });
      }
    }
  }

  Future<void> _askEnableBiometric() async {
    if (!mounted) return;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.fingerprint, color: AppColors.primary, size: 28),
            SizedBox(width: 10),
            Text('Enable Biometric?'),
          ],
        ),
        content: const Text(
          'Unlock the app quickly with your fingerprint or face recognition.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enable'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _settings.setBiometricEnabled(true);
    }
  }

  Future<void> _tryBiometric() async {
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: 'Unlock Money App',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      if (authenticated && mounted) {
        _unlock();
      }
    } catch (_) {}
  }

  void _unlock() {
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final title = _isSetup
        ? (_confirming ? 'Confirm Your PIN' : 'Create a PIN')
        : 'Enter Your PIN';
    final subtitle = _isSetup
        ? (_confirming
            ? 'Re-enter your 4-digit PIN'
            : 'Set a 4-digit PIN to secure your finances')
        : 'Enter your PIN to unlock';

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, Color(0xFF5B54E8), Color(0xFF4ECDC4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Lock icon
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isSetup ? Icons.lock_open_rounded : Icons.lock_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),

              // PIN dots with shake
              AnimatedBuilder(
                animation: _shakeController,
                builder: (context, _) {
                  final progress = _shakeController.value;
                  final dx = sin(progress * pi * 4) * 12 * (1 - progress);
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final filled = i < _pin.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          width: filled ? 22 : 20,
                          height: filled ? 22 : 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled ? Colors.white : Colors.transparent,
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                            boxShadow: filled
                                ? [
                                    BoxShadow(
                                      color:
                                          Colors.white.withValues(alpha: 0.4),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),

              // Error
              const SizedBox(height: 16),
              SizedBox(
                height: 20,
                child: _error.isNotEmpty
                    ? Text(
                        _error,
                        style: const TextStyle(
                          color: Color(0xFFFF6B6B),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      )
                    : null,
              ),

              const Spacer(flex: 1),

              // Number pad
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Column(
                  children: [
                    for (var row = 0; row < 4; row++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            if (row < 3) ...[
                              for (var col = 1; col <= 3; col++)
                                _numButton('${row * 3 + col}'),
                            ] else ...[
                              _biometricButton(),
                              _numButton('0'),
                              _backspaceButton(),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numButton(String digit) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => _onDigit(digit),
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.1),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          digit,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _backspaceButton() {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: _onBackspace,
      child: Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        child: Icon(
          Icons.backspace_outlined,
          color: Colors.white.withValues(alpha: 0.7),
          size: 26,
        ),
      ),
    );
  }

  Widget _biometricButton() {
    if (!_isSetup && _biometricAvailable && _biometricEnabled) {
      return InkWell(
        customBorder: const CircleBorder(),
        onTap: _tryBiometric,
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          child: Icon(
            Icons.fingerprint,
            color: Colors.white.withValues(alpha: 0.7),
            size: 32,
          ),
        ),
      );
    }
    return const SizedBox(width: 72, height: 72);
  }
}

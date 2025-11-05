import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

typedef TextTapCallback = void Function(String value);
typedef BackspaceTapCallback = void Function();
typedef SubmitTapCallback = void Function();
typedef VoidKeyCallback = void Function();

enum CustomKeyboardType { text, number, email, password, multiline }

enum ReturnKeyType { done, next, search, go, send }

/// Lightweight per-key pressable widget to avoid rebuilding the whole keyboard
class _PressableKey extends StatefulWidget {
  const _PressableKey({
    required this.label,
    required this.onTap,
    this.flex = 1,
    this.builder,
    this.onPointerDown,
    this.onPointerUp,
    this.onPointerCancel,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;
  final int flex;
  final Widget Function(bool pressed, ColorScheme cs, TextTheme tt, String label)? builder;
  final VoidCallback? onPointerDown;
  final VoidCallback? onPointerUp;
  final VoidCallback? onPointerCancel;

  @override
  State<_PressableKey> createState() => _PressableKeyState();
}

class _PressableKeyState extends State<_PressableKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Expanded(
      flex: widget.flex,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 8.h),
        child: Listener(
          onPointerDown: (_) {
            setState(() => _pressed = true);
            widget.onPointerDown?.call();
          },
          onPointerUp: (_) {
            setState(() => _pressed = false);
            widget.onPointerUp?.call();
          },
          onPointerCancel: (_) {
            setState(() => _pressed = false);
            widget.onPointerCancel?.call();
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Container(
              height: 50.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _pressed ? cs.primary.withOpacity(0.12) : Colors.transparent,
                border: Border(
                  bottom: BorderSide(
                    color: _pressed ? cs.primary.withOpacity(0.55) : cs.outline.withOpacity(0.28),
                    width: _pressed ? 2 : 1,
                  ),
                ),
              ),
              child: widget.builder?.call(_pressed, cs, tt, widget.label) ??
                  Text(
                    widget.label,
                    style: tt.titleMedium?.copyWith(
                      color: _pressed ? cs.primary : cs.onSurface,
                      fontWeight: FontWeight.w500,
                      fontSize: 18.sp,
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A simple, reusable on-screen keyboard with letters matching the Italian QWERTY layout.
/// Layout: QWERTY rows with underlined styling, controls (shift, space, backspace)
class CustomAlphanumericKeyboard extends StatefulWidget {
  final TextTapCallback onTextTap;
  final BackspaceTapCallback onBackspace;
  final SubmitTapCallback? onSubmit;
  final bool showSubmit;
  final CustomKeyboardType keyboardType;
  final ReturnKeyType returnKeyType;
  // Optional editing action hooks
  final VoidKeyCallback? onCopy;
  final VoidKeyCallback? onPaste;
  final VoidKeyCallback? onCut;
  final VoidKeyCallback? onUndo;
  final VoidKeyCallback? onRedo;

  const CustomAlphanumericKeyboard({
    super.key,
    required this.onTextTap,
    required this.onBackspace,
    this.onSubmit,
    this.showSubmit = true,
    this.keyboardType = CustomKeyboardType.text,
    this.returnKeyType = ReturnKeyType.done,
    this.onCopy,
    this.onPaste,
    this.onCut,
    this.onUndo,
    this.onRedo,
  });

  @override
  State<CustomAlphanumericKeyboard> createState() =>
      _CustomAlphanumericKeyboardState();
}

class _CustomAlphanumericKeyboardState
    extends State<CustomAlphanumericKeyboard> {
  bool _isNumericMode = false;
  bool _isSymbolsMode = false;
  bool _isShiftPressed = false;
  bool _isCapsLock = false;
  String? _pressedKey; // tracks which key is being pressed for visual feedback
  // Remove global pressed state; each key handles its pressed state locally

  // Hold-to-delete functionality
  bool _isBackspaceHeld = false;
  Timer? _backspaceTimer;

  @override
  void dispose() {
    _backspaceTimer?.cancel();
    super.dispose();
  }

  void _startBackspaceHold() {
    _isBackspaceHeld = true;
    widget.onBackspace(); // First immediate backspace

    // Start repeating backspace after initial delay
    _backspaceTimer =
        Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_isBackspaceHeld) {
        widget.onBackspace();
      } else {
        timer.cancel();
      }
    });
  }

  void _stopBackspaceHold() {
    _isBackspaceHeld = false;
    _backspaceTimer?.cancel();
    _backspaceTimer = null;
  }

  Widget _buildBackspaceKey({double? flex}) {
    final cs = Theme.of(context).colorScheme;
    return _PressableKey(
      label: 'backspace',
      flex: (flex ?? 1).round(),
      onTap: widget.onBackspace,
      onPointerDown: _startBackspaceHold,
      onPointerUp: _stopBackspaceHold,
      onPointerCancel: _stopBackspaceHold,
      builder: (pressed, _, __, ___) => Icon(
        Icons.backspace_outlined,
        color: (pressed || _isBackspaceHeld) ? cs.primary : cs.onSurface,
        size: 20.sp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Auto layout based on keyboardType
    final cs = Theme.of(context).colorScheme;
    final shouldForceNumeric = widget.keyboardType == CustomKeyboardType.number;
    final shouldPreferEmail = widget.keyboardType == CustomKeyboardType.email;

    final activeSymbols = _isSymbolsMode;
    final activeNumeric = shouldForceNumeric || _isNumericMode;

    return RepaintBoundary(
      child: Container(
      color: cs.surface,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 16.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (activeSymbols)
            ..._buildSymbolsLayout()
          else if (activeNumeric)
            ..._buildNumericLayout()
          else
            ..._buildAlphanumericLayout(preferEmail: shouldPreferEmail),
          // Removed submit/done button row
        ],
      ),
    ));
  }

  // return label removed with submit row

  // Removed submit row

  List<Widget> _buildNumericLayout() {
    final cs = Theme.of(context).colorScheme;

    Widget buildNumericKey(String label,
        {VoidCallback? onTap, double? flex, bool isSpecial = false}) {
      return _PressableKey(
        label: label,
        flex: (flex ?? 1).round(),
        onTap: onTap,
        builder: (pressed, cs2, tt, lab) => isSpecial
            ? Icon(
                lab == 'backspace' ? Icons.backspace_outlined : Icons.abc,
                color: pressed ? cs2.primary : cs2.onSurface,
                size: 20.sp,
              )
            : Text(
                lab,
                style: tt.titleMedium?.copyWith(
                  color: pressed ? cs2.primary : cs2.onSurface,
                  fontWeight: FontWeight.w500,
                  fontSize: 18.sp,
                ),
              ),
      );
    }

    return [
      // First row: 1 2 3
      Row(
        children: [
          buildNumericKey('1', onTap: () => widget.onTextTap('1')),
          buildNumericKey('2', onTap: () => widget.onTextTap('2')),
          buildNumericKey('3', onTap: () => widget.onTextTap('3')),
        ],
      ),
      // Second row: 4 5 6
      Row(
        children: [
          buildNumericKey('4', onTap: () => widget.onTextTap('4')),
          buildNumericKey('5', onTap: () => widget.onTextTap('5')),
          buildNumericKey('6', onTap: () => widget.onTextTap('6')),
        ],
      ),
      // Third row: 7 8 9
      Row(
        children: [
          buildNumericKey('7', onTap: () => widget.onTextTap('7')),
          buildNumericKey('8', onTap: () => widget.onTextTap('8')),
          buildNumericKey('9', onTap: () => widget.onTextTap('9')),
        ],
      ),
      // Fourth row: ABC 0 Backspace
      Row(
        children: [
          buildNumericKey('ABC',
              flex: 1.2,
              isSpecial: true,
              onTap: () => setState(() => _isNumericMode = false)),
          buildNumericKey('0', onTap: () => widget.onTextTap('0')),
          _buildBackspaceKey(flex: 1.2),
        ],
      ),
    ];
  }

  List<Widget> _buildAlphanumericLayout({bool preferEmail = false}) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    Widget buildAlphaKey(String label,
        {double? flex, VoidCallback? onTap, bool isSpecial = false}) {
      final display = (_isShiftPressed || _isCapsLock) && !isSpecial
          ? label.toUpperCase()
          : label.toLowerCase();
      return _PressableKey(
        label: display,
        flex: (flex ?? 1).round(),
        onTap: onTap,
        builder: (pressed, cs2, tt, lab) {
          if (isSpecial) {
            final icon = label == 'backspace'
                ? Icons.backspace_outlined
                : (label == 'caps'
                    ? Icons.keyboard_capslock
                    : Icons.keyboard_arrow_up);
            final active = (label == 'shift' && (_isShiftPressed || _isCapsLock)) ||
                (label == 'caps' && _isCapsLock);
            return Icon(icon, color: pressed || active ? cs2.primary : cs2.onSurface, size: 20.sp);
          }
          return Text(
            lab,
            style: tt.titleMedium?.copyWith(
              color: pressed ? cs2.primary : cs2.onSurface,
              fontWeight: FontWeight.w500,
              fontSize: 18.sp,
            ),
          );
        },
      );
    }

    Widget buildWideAlphaKey(String label,
        {double flex = 2, VoidCallback? onTap}) {
      return _PressableKey(
        label: label,
        flex: flex.round(),
        onTap: onTap,
        builder: (pressed, cs2, tt, lab) => Text(
          lab,
          style: tt.bodyMedium?.copyWith(
            color: pressed ? cs2.primary : cs2.onSurface.withOpacity(0.7),
            fontWeight: FontWeight.w400,
            fontSize: 16.sp,
          ),
        ),
      );
    }

    return [
      // First row: Q W E R T Y U I O P
      Row(
        children: [
          for (final k in ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'])
            buildAlphaKey(k, onTap: () {
              final char =
                  (_isShiftPressed || _isCapsLock) ? k.toUpperCase() : k;
              widget.onTextTap(char);
              // Turn off shift after typing one character (but keep caps lock)
              if (_isShiftPressed && !_isCapsLock) {
                setState(() => _isShiftPressed = false);
              }
            }),
        ],
      ),
      // Second row: A S D F G H J K L
      Row(
        children: [
          for (final k in ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'])
            buildAlphaKey(k, onTap: () {
              final char =
                  (_isShiftPressed || _isCapsLock) ? k.toUpperCase() : k;
              widget.onTextTap(char);
              // Turn off shift after typing one character (but keep caps lock)
              if (_isShiftPressed && !_isCapsLock) {
                setState(() => _isShiftPressed = false);
              }
            }),
        ],
      ),
      // Third row: Shift Z X C V B N M Backspace
      Row(
        children: [
          buildAlphaKey('shift', flex: 1.2, isSpecial: true, onTap: () {
            setState(() {
              if (_isCapsLock) {
                // If caps lock is on, turn it off
                _isCapsLock = false;
                _isShiftPressed = false;
              } else if (_isShiftPressed) {
                // If shift is pressed, turn on caps lock
                _isCapsLock = true;
                _isShiftPressed = false;
              } else {
                // If neither is active, turn on shift
                _isShiftPressed = true;
              }
            });
          }),
          for (final k in ['z', 'x', 'c', 'v', 'b', 'n', 'm'])
            buildAlphaKey(k, onTap: () {
              final char =
                  (_isShiftPressed || _isCapsLock) ? k.toUpperCase() : k;
              widget.onTextTap(char);
              // Turn off shift after typing one character (but keep caps lock)
              if (_isShiftPressed && !_isCapsLock) {
                setState(() => _isShiftPressed = false);
              }
            }),
          _buildBackspaceKey(flex: 1.2),
        ],
      ),
      // Fourth row: 123, email helpers, space, symbols
      Row(
        children: [
          buildWideAlphaKey('123',
              flex: 1.5, onTap: () => setState(() => _isNumericMode = true)),
          if (preferEmail) ...[
            buildWideAlphaKey('@', flex: 1, onTap: () => widget.onTextTap('@')),
            buildWideAlphaKey('.com',
                flex: 1.5, onTap: () => widget.onTextTap('.com')),
          ] else ...[
            buildWideAlphaKey('@', flex: 1, onTap: () => widget.onTextTap('@')),
            buildWideAlphaKey('.', flex: 1, onTap: () => widget.onTextTap('.')),
          ],
          buildWideAlphaKey('space',
              flex: 3, onTap: () => widget.onTextTap(' ')),
          buildWideAlphaKey('!@#',
              flex: 1.5,
              onTap: () => setState(() {
                    _isSymbolsMode = true;
                    _isNumericMode = false;
                  })),
        ],
      ),
    ];
  }

  List<Widget> _buildSymbolsLayout() {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    Widget buildSymbolKey(String label,
        {VoidCallback? onTap, double? flex, bool isSpecial = false}) {
      return _PressableKey(
        label: label,
        flex: (flex ?? 1).round(),
        onTap: onTap,
        builder: (pressed, cs, tt, lab) => isSpecial
            ? Icon(
                lab == 'backspace' ? Icons.backspace_outlined : Icons.abc,
                color: pressed ? cs.primary : cs.onSurface,
                size: 20.sp,
              )
            : Text(
                lab,
                style: tt.titleMedium?.copyWith(
                  color: pressed ? cs.primary : cs.onSurface,
                  fontWeight: FontWeight.w500,
                  fontSize: 18.sp,
                ),
              ),
      );
    }

    Widget buildWideSymbolKey(String label,
        {double flex = 2, VoidCallback? onTap}) {
      return _PressableKey(
        label: label,
        flex: flex.round(),
        onTap: onTap,
        builder: (pressed, cs, tt, lab) => Text(
          lab,
          style: tt.bodyMedium?.copyWith(
            color: pressed ? cs.primary : cs.onSurface.withOpacity(0.7),
            fontWeight: FontWeight.w400,
            fontSize: 16.sp,
          ),
        ),
      );
    }

    return [
      // First row: ! @ # $ % ^ & * ( )
      Row(
        children: [
          for (final symbol in [
            '!',
            '@',
            '#',
            '\$',
            '%',
            '^',
            '&',
            '*',
            '(',
            ')'
          ])
            buildSymbolKey(symbol, onTap: () => widget.onTextTap(symbol)),
        ],
      ),
      // Second row: - _ = + [ ] { } | \
      Row(
        children: [
          for (final symbol in ['-', '_', '=', '+', '[', ']', '{', '}', '|'])
            buildSymbolKey(symbol, onTap: () => widget.onTextTap(symbol)),
        ],
      ),
      // Third row: ; : " ' < > . ? /
      Row(
        children: [
          for (final symbol in [';', ':', '"', "'", '<', '>', '.', '?', '/'])
            buildSymbolKey(symbol, onTap: () => widget.onTextTap(symbol)),
        ],
      ),
      // Fourth row: actions, space, backspace
      Row(
        children: [
          buildWideSymbolKey('ABC',
              flex: 2,
              onTap: () => setState(() {
                    _isSymbolsMode = false;
                    _isNumericMode = false;
                  })),
          // Optional clipboard and edit actions
          if (widget.onCopy != null)
            buildSymbolKey('copy', onTap: widget.onCopy),
          if (widget.onPaste != null)
            buildSymbolKey('paste', onTap: widget.onPaste),
          if (widget.onCut != null) buildSymbolKey('cut', onTap: widget.onCut),
          if (widget.onUndo != null)
            buildSymbolKey('undo', onTap: widget.onUndo),
          if (widget.onRedo != null)
            buildSymbolKey('redo', onTap: widget.onRedo),
          buildWideSymbolKey('space',
              flex: 4, onTap: () => widget.onTextTap(' ')),
          _buildBackspaceKey(flex: 2),
        ],
      ),
    ];
  }
}

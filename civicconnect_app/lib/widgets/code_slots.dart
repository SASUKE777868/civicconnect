import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';

enum CodeSlotsStatus { idle, error, success }

/// Flutter port of the React Bits `<CodeSlots />` OTP input component.
/// Supports spring-like fill & digit-rise animations, blinking caret,
/// cascade error drain, and expanding success checkmark wash.
class CodeSlots extends StatefulWidget {
  const CodeSlots({
    super.key,
    this.length = 6,
    this.initialValue = '',
    this.onChange,
    this.onComplete,
    this.status = CodeSlotsStatus.idle,
    this.mask = false,
    this.caret = true,
    this.disabled = false,
    this.autoFocus = false,
    this.accentColor = AppColors.primary,
    this.inkColor = AppColors.primaryDark,
    this.slotColor = AppColors.primaryContainer,
    this.digitColor = Colors.white,
    this.dangerColor = AppColors.error,
    this.slotSize = 46,
    this.gap = 8,
    this.radius = 12,
    this.settle = const Duration(milliseconds: 280),
    this.rise = 8,
    this.cascadeMs = 24,
  });

  final int length;
  final String initialValue;
  final ValueChanged<String>? onChange;
  final ValueChanged<String>? onComplete;
  final CodeSlotsStatus status;
  final bool mask;
  final bool caret;
  final bool disabled;
  final bool autoFocus;
  final Color accentColor;
  final Color inkColor;
  final Color slotColor;
  final Color digitColor;
  final Color dangerColor;
  final double slotSize;
  final double gap;
  final double radius;
  final Duration settle;
  final double rise;
  final int cascadeMs;

  @override
  State<CodeSlots> createState() => _CodeSlotsState();
}

class _CodeSlotsState extends State<CodeSlots> with TickerProviderStateMixin {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  late final AnimationController _caretController;
  late final AnimationController _successController;

  String _code = '';
  bool _focused = false;
  bool _isDraining = false;
  Timer? _drainTimer;

  @override
  void initState() {
    super.initState();
    _code = _digitsOnly(widget.initialValue);
    _controller = TextEditingController(text: _code);
    _focusNode = FocusNode()
      ..addListener(() {
        if (mounted) {
          setState(() => _focused = _focusNode.hasFocus);
        }
      });

    _caretController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: widget.status == CodeSlotsStatus.success ? 1.0 : 0.0,
    );

    if (widget.autoFocus && !widget.disabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(covariant CodeSlots oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.status == CodeSlotsStatus.success &&
        oldWidget.status != CodeSlotsStatus.success) {
      _successController.forward();
    } else if (widget.status != CodeSlotsStatus.success &&
        oldWidget.status == CodeSlotsStatus.success) {
      _successController.reverse();
    }

    if (widget.status == CodeSlotsStatus.error &&
        oldWidget.status != CodeSlotsStatus.error &&
        _code.isNotEmpty) {
      _startErrorDrain();
    }
  }

  @override
  void dispose() {
    _drainTimer?.cancel();
    _caretController.dispose();
    _successController.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  String _digitsOnly(String raw) {
    final clean = raw.replaceAll(RegExp(r'\D'), '');
    return clean.length > widget.length ? clean.substring(0, widget.length) : clean;
  }

  void _startErrorDrain() {
    _isDraining = true;
    final filledLen = _code.length;
    final totalDelay =
        (filledLen > 0 ? (filledLen - 1) * widget.cascadeMs : 0) +
        widget.settle.inMilliseconds;

    _drainTimer?.cancel();
    _drainTimer = Timer(Duration(milliseconds: totalDelay), () {
      if (!mounted) return;
      setState(() {
        _isDraining = false;
        _code = '';
        _controller.clear();
      });
      widget.onChange?.call('');
    });
  }

  void _handleTextChanged(String raw) {
    if (widget.disabled ||
        _isDraining ||
        widget.status == CodeSlotsStatus.success) {
      return;
    }

    final clean = _digitsOnly(raw);
    if (clean != _controller.text) {
      _controller.value = TextEditingValue(
        text: clean,
        selection: TextSelection.collapsed(offset: clean.length),
      );
    }

    final prev = _code;
    setState(() => _code = clean);
    widget.onChange?.call(clean);

    if (prev.length < widget.length && clean.length == widget.length) {
      widget.onComplete?.call(clean);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slotHeight = (widget.slotSize * 1.18).roundToDouble();
    final clampedRadius = widget.radius.clamp(0.0, widget.slotSize / 2);
    final activeIndex =
        _code.length >= widget.length ? widget.length - 1 : _code.length;
    final totalWidth =
        widget.length * widget.slotSize + (widget.length - 1) * widget.gap;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: widget.disabled ? 0.5 : 1.0,
      child: Center(
        child: GestureDetector(
          onTap: () {
            if (!widget.disabled && widget.status != CodeSlotsStatus.success) {
              _focusNode.requestFocus();
            }
          },
          child: SizedBox(
            width: totalWidth,
            height: slotHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Hidden numeric input for native keyboard, paste & SMS OTP autofill
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.0,
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: !widget.disabled &&
                          widget.status != CodeSlotsStatus.success,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      maxLength: widget.length,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(widget.length),
                      ],
                      onChanged: _handleTextChanged,
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),

                // Digit Slots Row
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(widget.length, (i) {
                    final hasChar = i < _code.length;
                    final char = hasChar ? (widget.mask ? '•' : _code[i]) : '';
                    final isActive = _focused &&
                        !widget.disabled &&
                        widget.status != CodeSlotsStatus.success &&
                        i == activeIndex;
                    final showCaret = widget.caret &&
                        isActive &&
                        !hasChar &&
                        !_isDraining;

                    return Padding(
                      padding: EdgeInsets.only(
                        right: i < widget.length - 1 ? widget.gap : 0,
                      ),
                      child: _CodeSlotCell(
                        char: char,
                        filled: hasChar && !_isDraining,
                        active: isActive,
                        isError: widget.status == CodeSlotsStatus.error,
                        showCaret: showCaret,
                        caretAnimation: _caretController,
                        size: widget.slotSize,
                        height: slotHeight,
                        radius: clampedRadius,
                        rise: widget.rise,
                        settle: widget.settle,
                        accentColor: widget.accentColor,
                        inkColor: widget.inkColor,
                        slotColor: widget.slotColor,
                        digitColor: widget.digitColor,
                        dangerColor: widget.dangerColor,
                      ),
                    );
                  }),
                ),

                // Expanding Success Wash + Checkmark
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _successController,
                    builder: (context, _) {
                      final t = Curves.easeOutCubic.transform(
                        _successController.value,
                      );
                      if (t <= 0.01) return const SizedBox.shrink();
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(clampedRadius),
                        child: Align(
                          alignment: Alignment.center,
                          child: FractionallySizedBox(
                            widthFactor: t,
                            heightFactor: 1.0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: widget.accentColor,
                                borderRadius: BorderRadius.circular(clampedRadius),
                              ),
                              child: Center(
                                child: Transform.scale(
                                  scale: 0.75 + 0.25 * t,
                                  child: Icon(
                                    Icons.check_rounded,
                                    color: widget.digitColor,
                                    size: widget.slotSize * 0.6,
                                  ),
                                ),
                              ),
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
        ),
      ),
    );
  }
}

class _CodeSlotCell extends StatelessWidget {
  const _CodeSlotCell({
    required this.char,
    required this.filled,
    required this.active,
    required this.isError,
    required this.showCaret,
    required this.caretAnimation,
    required this.size,
    required this.height,
    required this.radius,
    required this.rise,
    required this.settle,
    required this.accentColor,
    required this.inkColor,
    required this.slotColor,
    required this.digitColor,
    required this.dangerColor,
  });

  final String char;
  final bool filled;
  final bool active;
  final bool isError;
  final bool showCaret;
  final Animation<double> caretAnimation;
  final double size;
  final double height;
  final double radius;
  final double rise;
  final Duration settle;
  final Color accentColor;
  final Color inkColor;
  final Color slotColor;
  final Color digitColor;
  final Color dangerColor;

  @override
  Widget build(BuildContext context) {
    final baseBg = isError
        ? Color.lerp(slotColor, dangerColor, 0.2)!
        : (active ? Color.lerp(slotColor, inkColor, 0.08)! : slotColor);
    final fillBg = isError ? dangerColor : accentColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: height,
      decoration: BoxDecoration(
        color: baseBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isError
              ? dangerColor
              : (active ? inkColor : accentColor.withValues(alpha: 0.25)),
          width: active || isError ? 1.6 : 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Spring-like landing fill
            AnimatedScale(
              scale: filled ? 1.0 : 0.0,
              duration: settle,
              curve: filled ? Curves.easeOutBack : Curves.easeIn,
              child: Container(
                decoration: BoxDecoration(
                  color: fillBg,
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),
            ),

            // Rising digit
            if (char.isNotEmpty)
              TweenAnimationBuilder<double>(
                key: ValueKey('$char-$filled'),
                tween: Tween(begin: filled ? 0.0 : 1.0, end: filled ? 1.0 : 0.0),
                duration: settle,
                curve: Curves.easeOutCubic,
                builder: (context, t, child) {
                  return Transform.translate(
                    offset: Offset(0, (1.0 - t) * rise),
                    child: Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: child,
                    ),
                  );
                },
                child: Text(
                  char,
                  style: TextStyle(
                    fontSize: (size * 0.5).roundToDouble(),
                    fontWeight: FontWeight.w700,
                    color: digitColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),

            // Blinking caret
            if (showCaret)
              FadeTransition(
                opacity: caretAnimation,
                child: Container(
                  width: 1.8,
                  height: height * 0.46,
                  decoration: BoxDecoration(
                    color: inkColor,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/services/app_store.dart';
import '../core/services/photo_service.dart';

const navy = Color(0xFF1C3D70);
const coral = Color(0xFFFF8C59);
const ink = Color(0xFF1D1C18);
const muted = Color(0xFF736D62);
const cream = Color(0xFFF8F0E8);
const gold = Color(0xFFD8A010);
const moods = <String, Color>{
  'navy': navy,
  'coral': Color(0xFFE78174),
  'fog': Color(0xFFCCC8C2),
  'charcoal': Color(0xFF30312E),
  'sage': Color(0xFF7B9A85),
  'gold': Color(0xFFE1B25F),
  'plum': Color(0xFF987B9E),
  'teal': Color(0xFF5D9692),
};

Color moodColor(String id) => moods[id] ?? navy;

TextStyle serif(
  double size, {
  FontWeight weight = FontWeight.w700,
  Color? color,
}) => TextStyle(
  fontFamily: 'PlayfairDisplay',
  fontSize: size,
  fontWeight: weight,
  height: 1.15,
  color: color,
);

ThemeData appTheme(AppStore store) {
  final dark = store.darkMode;
  final accent = switch (store.activeTheme) {
    'theme_mint' => navy,
    'theme_peach' => const Color(0xFF54816A),
    'theme_dusk' => const Color(0xFFE78174),
    _ => coral,
  };
  var background = dark
      ? const Color(0xFF23272E)
      : switch (store.activeTheme) {
          'theme_mint' => const Color(0xFFFCFAF6),
          'theme_peach' => const Color(0xFFF0F3EC),
          'theme_dusk' => const Color(0xFFF7EDE8),
          _ => cream,
        };
  if (!dark) {
    background = switch (store.activeBackground) {
      'bg_soft' => const Color(0xFFFBF8F2),
      'bg_dusk' => const Color(0xFFF4E2D6),
      _ => background,
    };
  }
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: accent,
    surface: background,
    onSurface: dark ? const Color(0xFFF5F1EB) : ink,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Outfit',
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: ThemeData(
      brightness: scheme.brightness,
    ).textTheme.apply(fontFamily: 'Outfit'),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFFEEE5DA) : navy,
    ),
    dividerColor: scheme.onSurface.withValues(alpha: .08),
  );
}

class InkStroke extends StatelessWidget {
  final Color color;
  final double height;
  final double thickness;
  final bool dot;
  final double progress;
  final String label;
  const InkStroke({
    super.key,
    this.color = navy,
    this.height = 24,
    this.thickness = 2.7,
    this.dot = true,
    this.progress = .95,
    this.label = 'Mood ink',
  });

  @override
  Widget build(BuildContext context) {
    final skin = context
        .dependOnInheritedWidgetOfExactType<AppScope>()
        ?.store
        .activeSkin;
    final width = switch (skin) {
      'skin_sharp' => 1.5,
      'skin_soft' => 4.2,
      _ => thickness,
    };
    return Semantics(
      label: label,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _StrokePainter(
            color,
            width,
            dot,
            progress,
            skin == 'skin_glow',
          ),
        ),
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  final Color color;
  final double thickness;
  final bool dot;
  final double progress;
  final bool glow;
  _StrokePainter(
    this.color,
    this.thickness,
    this.dot,
    this.progress,
    this.glow,
  );
  double _y(double x, double width, double height) =>
      height / 2 - math.sin(x / width * math.pi * 16) * math.min(4, height / 4);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0) return;
    final path = Path()..moveTo(0, _y(0, size.width, size.height));
    for (double x = 1; x <= size.width; x++) {
      path.lineTo(x, _y(x, size.width, size.height));
    }
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: .4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: .92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );
    if (dot) {
      final x = size.width * progress.clamp(0, 1);
      canvas.drawCircle(
        Offset(x, _y(x, size.width, size.height)),
        4.5,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.thickness != thickness ||
      old.glow != glow ||
      old.dot != dot;
}

class InkPage extends StatelessWidget {
  final Widget child;
  final bool waves;
  final PreferredSizeWidget? appBar;
  final Widget? drawer;
  final Widget? bottom;
  const InkPage({
    super.key,
    required this.child,
    this.waves = true,
    this.appBar,
    this.drawer,
    this.bottom,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    drawer: drawer,
    body: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _PaperPainter(
                context
                        .dependOnInheritedWidgetOfExactType<AppScope>()
                        ?.store
                        .activeBackground ??
                    'bg_default',
                Theme.of(context).brightness == Brightness.dark,
              ),
            ),
          ),
        ),
        if (waves)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 176,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HillsPainter(
                  Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
        SafeArea(top: appBar == null, child: child),
      ],
    ),
    bottomNavigationBar: bottom,
  );
}

class _PaperPainter extends CustomPainter {
  final String style;
  final bool dark;
  _PaperPainter(this.style, this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    if (style == 'bg_default') return;
    if (style == 'bg_grid') {
      final paint = Paint()
        ..color = (dark ? Colors.white : navy).withValues(alpha: .055)
        ..strokeWidth = .7;
      for (double y = 24; y < size.height; y += 28) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      for (double x = 24; x < size.width; x += 28) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
    } else {
      final wash = style == 'bg_dusk' ? coral : navy;
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(.8, -.5),
            radius: 1.2,
            colors: [
              wash.withValues(alpha: dark ? .13 : .065),
              Colors.transparent,
            ],
          ).createShader(Offset.zero & size),
      );
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) =>
      old.style != style || old.dark != dark;
}

class _HillsPainter extends CustomPainter {
  final bool dark;
  _HillsPainter(this.dark);
  @override
  void paint(Canvas c, Size s) {
    final a = Path()
      ..moveTo(0, s.height * .64)
      ..quadraticBezierTo(
        s.width * .24,
        -s.height * .08,
        s.width * .48,
        s.height * .44,
      )
      ..quadraticBezierTo(
        s.width * .74,
        -s.height * .22,
        s.width,
        s.height * .37,
      )
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(
      a,
      Paint()..color = dark ? const Color(0xFF35404F) : const Color(0xFFD5D8DD),
    );
    final b = Path()
      ..moveTo(0, s.height * .8)
      ..quadraticBezierTo(
        s.width * .29,
        s.height * .1,
        s.width * .55,
        s.height * .69,
      )
      ..quadraticBezierTo(s.width * .82, s.height * .03, s.width, s.height * .6)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(
      b,
      Paint()..color = dark ? const Color(0xFF263449) : const Color(0xFF91A0B6),
    );
  }

  @override
  bool shouldRepaint(_HillsPainter old) => old.dark != dark;
}

class CoinChip extends StatelessWidget {
  final AppStore store;
  final VoidCallback? onTap;
  const CoinChip({super.key, required this.store, this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your stars',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: .9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: coral.withValues(alpha: .35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.monetization_on, color: gold, size: 19),
            const SizedBox(width: 6),
            Text(
              store.coins.toString(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

class PhotoView extends StatefulWidget {
  final String path;
  final double aspectRatio;
  const PhotoView({super.key, required this.path, this.aspectRatio = 1.85});
  @override
  State<PhotoView> createState() => _PhotoViewState();
}

class _PhotoViewState extends State<PhotoView> {
  late Future<Uint8List?> _bytes;
  @override
  void initState() {
    super.initState();
    _bytes = PhotoService.read(widget.path);
  }

  @override
  void didUpdateWidget(PhotoView old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) _bytes = PhotoService.read(widget.path);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: AspectRatio(
      aspectRatio: widget.aspectRatio,
      child: widget.path == 'demo:sunset'
          ? const CustomPaint(painter: SunsetPainter())
          : FutureBuilder<Uint8List?>(
              future: _bytes,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.data == null) {
                  return const ColoredBox(
                    color: Color(0xFFE8E2DA),
                    child: Center(
                      child: Text(
                        'Photo unavailable',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  );
                }
                return Image.memory(
                  snapshot.data!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Text('Photo unavailable')),
                );
              },
            ),
    ),
  );
}

/// Illustration for the opt-in test fixture only. A fresh install has no
/// generated journal, image, purchase or wallet balance.
class SunsetPainter extends CustomPainter {
  const SunsetPainter();
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF6BA62),
            Color(0xFFDEB777),
            Color(0xFFD8745C),
            Color(0xFF7E4C87),
            Color(0xFF37314E),
          ],
          stops: [0, .27, .28, .73, 1],
        ).createShader(Offset.zero & s),
    );
    final center = Offset(s.width * .65, s.height * .25);
    for (var i = 5; i >= 1; i--) {
      c.drawCircle(
        center,
        s.width * (.065 + i * .032),
        Paint()..color = const Color(0xFFFFD27C).withValues(alpha: .075),
      );
    }
    c.drawCircle(
      center,
      s.width * .061,
      Paint()..color = const Color(0xFFFFE7A3),
    );
    final path = Path()
      ..moveTo(0, s.height * .83)
      ..lineTo(s.width * .07, s.height * .78)
      ..lineTo(s.width * .14, s.height * .88)
      ..lineTo(s.width * .2, s.height * .81)
      ..lineTo(s.width * .27, s.height * .94)
      ..lineTo(s.width * .34, s.height * .9)
      ..lineTo(s.width * .39, s.height)
      ..lineTo(s.width * .63, s.height)
      ..lineTo(s.width * .65, s.height * .93)
      ..lineTo(s.width * .72, s.height * .87)
      ..lineTo(s.width * .78, s.height * .92)
      ..lineTo(s.width * .85, s.height * .79)
      ..lineTo(s.width * .91, s.height * .88)
      ..lineTo(s.width, s.height * .78)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(path, Paint()..color = const Color(0xFF1E1923));
  }

  @override
  bool shouldRepaint(SunsetPainter old) => false;
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
  );
}

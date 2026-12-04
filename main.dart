import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'photo.dart';
import 'crossword.dart';

const yellow = Color(0xFFFFD43B), red = Color(0xFFE2434B), green = Color(0xFF1FC47A), greenD = Color(0xFF0E8F55);
const violet = Color(0xFF2B1D8A), keyC = Color(0xFF6A2DD6), keyD = Color(0xFF3F1699), ink = Color(0xFF3A1A8C);
const cream = Color(0xFFFFE9DC), creamD = Color(0xFFE79B86), gold = Color(0xFFFFC94D), cyan = Color(0xFF5DF2FF);
const blue = Color(0xFF3C9DF0), blueD = Color(0xFF1F6FBF), pink = Color(0xFFFF8BD8);
final _photo = base64Decode(kPhotoB64);

// ---- Score rules (easy to change) ----
const int kCorrectGems = 100; // gems for every correct name
const int kWrongPenalty = 10; // gems lost for every wrong answer
const int kHintCost = 25; // gems lost when a hint is used
const int kMaxHints = 5; // hints in the whole game

// OPTIONAL: real X (Twitter) handles used for tagging in the final journey.
// Format: 'NAME_IN_CAPITALS': '@handle'. Names not listed are shown as plain names.
const Map<String, String> kHandles = {
  // 'NIKHIL': '@handle',
};

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'WHO ASKED THAT?',
    theme: ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: const Color(0xFF22135E)),
    home: const Home(),
  ));
}

class P {
  double x, y, vx, vy, r, v, h;
  int l = 90;
  bool amb, spark;
  P({required this.amb, this.spark = false, required this.x, required this.y, this.vx = 0, this.vy = 0, required this.r, this.v = 0, this.h = 0});
}

class HintLog {
  final int ask; // question Armaan had to answer to unlock the hint
  String gave = ''; // the answer he typed
  int tries = 0; // wrong tries while unlocking
  bool gaveUp = false; // true if he could not answer and gave the hint up
  int reveal = -1; // question that received the hint letter
  String letters = ''; // revealed letters
  HintLog(this.ask);
}

class Fx extends CustomPainter {
  final List<P> ps;
  Fx(this.ps, Listenable l) : super(repaint: l);
  @override
  void paint(Canvas c, Size s) {
    for (final p in ps) {
      if (p.amb) {
        p.y -= p.v;
        if (p.y < 0) p.y = s.height;
        c.drawCircle(Offset(p.x % s.width, p.y), p.r, Paint()..color = Colors.white.withOpacity(.25));
      } else if (p.spark) {
        p.x += p.vx; p.y += p.vy; p.vy += .06; p.vx *= .985; p.l--;
        final f = (p.l / 90).clamp(0.0, 1.0).toDouble();
        final col = HSLColor.fromAHSL(f, p.h % 360, 1, .65).toColor();
        c.drawCircle(Offset(p.x, p.y), p.r * (.3 + f * .7), Paint()..color = col);
      } else {
        p.x += p.vx; p.y += p.vy; p.vy += .15; p.l--;
        final col = HSLColor.fromAHSL((p.l / 90).clamp(0, 1).toDouble(), p.h, .9, .6).toColor();
        c.drawRect(Rect.fromLTWH(p.x, p.y, p.r, p.r * 1.6), Paint()..color = col);
      }
    }
    ps.removeWhere((p) => !p.amb && p.l <= 0);
  }
  @override
  bool shouldRepaint(Fx o) => true;
}

class CakePainter extends CustomPainter {
  final Animation<double> a;
  CakePainter(this.a) : super(repaint: a);

  void tier(Canvas c, Rect r, List<Color> cols) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height * .12));
    c.drawRRect(rr, Paint()..shader = LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [cols[1], cols[0], cols[0], cols[1]], stops: const [0, .3, .65, 1]).createShader(r));
    c.drawRRect(rr, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withOpacity(.16), Colors.transparent, Colors.black.withOpacity(.18)]).createShader(r));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * .08, r.top + r.height * .3, r.width * .04, r.height * .55), const Radius.circular(4)), Paint()..color = Colors.white.withOpacity(.22));
    const n = 6;
    final dw = r.width / n;
    final p = Path()..moveTo(r.left, r.top - r.height * .05)..lineTo(r.right, r.top - r.height * .05);
    for (var i = n - 1; i >= 0; i--) {
      final x1 = r.left + dw * (i + 1), x0 = r.left + dw * i;
      final dep = r.height * (i.isEven ? .34 : .2);
      p.lineTo(x1, r.top + dep * .5);
      p.quadraticBezierTo((x0 + x1) / 2, r.top + dep * 1.6, x0, r.top + dep * .5);
    }
    p.close();
    c.drawShadow(p, Colors.black38, 3, false);
    c.drawPath(p, Paint()..color = Colors.white);
    c.drawOval(Rect.fromLTWH(r.left, r.top - r.height * .14, r.width, r.height * .2), Paint()..color = const Color(0xFFFFF6F2));
    for (var i = 0; i < 7; i++) {
      final x = r.left + r.width * (.07 + i * .143), y = r.top - r.height * .02;
      c.drawCircle(Offset(x, y), r.width * .034, Paint()..shader = RadialGradient(center: const Alignment(-.4, -.4), colors: const [Colors.white, Color(0xFFFFDDE8)]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r.width * .034)));
    }
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, t = a.value;
    c.drawOval(Rect.fromLTWH(w * .0, h * .84, w * 1.0, h * .16), Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.drawOval(Rect.fromLTWH(w * .02, h * .83, w * .96, h * .15), Paint()..color = const Color(0xFFCFC8F0));
    c.drawOval(Rect.fromLTWH(w * .06, h * .82, w * .88, h * .13), Paint()..shader = const LinearGradient(colors: [Color(0xFFEDEBFA), Colors.white, Color(0xFFEDEBFA)]).createShader(Rect.fromLTWH(w * .06, h * .82, w * .88, h * .13)));
    final low = Rect.fromLTWH(w * .12, h * .50, w * .76, h * .35);
    tier(c, low, const [Color(0xFFFF8FB8), Color(0xFFC72F69)]);
    final rnd = Random(3);
    for (var i = 0; i < 18; i++) {
      final x = low.left + rnd.nextDouble() * low.width, y = low.top + low.height * (.62 + rnd.nextDouble() * .3);
      c.drawLine(Offset(x, y), Offset(x + 5, y + 2), Paint()..color = [Colors.white, gold, cyan, const Color(0xFF9B5CFF)][i % 4]..strokeWidth = 3..strokeCap = StrokeCap.round);
    }
    final tp = TextPainter(
      text: TextSpan(text: 'Happy Birthday', style: TextStyle(color: Colors.white, fontSize: w * .072, fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, shadows: const [Shadow(color: Colors.black26, offset: Offset(0, 1), blurRadius: 2)])),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(low.center.dx - tp.width / 2, low.top + low.height * .40));
    final up = Rect.fromLTWH(w * .26, h * .28, w * .48, h * .25);
    tier(c, up, const [Color(0xFF8A5236), Color(0xFF3E1D10)]);
    for (var i = 0; i < 3; i++) {
      final x = up.left + up.width * (.22 + i * .28), base = up.top - 2, ch = h * .15;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - w * .02, base - ch, w * .04, ch), const Radius.circular(3)), Paint()..color = [const Color(0xFF5DF2FF), gold, const Color(0xFFFF8BD8)][i]);
      c.drawRect(Rect.fromLTWH(x - w * .012, base - ch, w * .008, ch), Paint()..color = Colors.white38);
      final fl = sin(t * 6.283 * 3 + i * 2) * w * .008, fy = base - ch;
      c.drawCircle(Offset(x, fy - h * .035), w * .07, Paint()..color = const Color(0x55FFC94D)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
      final fp = Path()..moveTo(x + fl, fy - h * .085)..quadraticBezierTo(x + w * .035, fy - h * .025, x, fy)..quadraticBezierTo(x - w * .035, fy - h * .025, x + fl, fy - h * .085);
      c.drawPath(fp, Paint()..color = const Color(0xFFFF9A1F));
      c.drawCircle(Offset(x, fy - h * .028), w * .013, Paint()..color = const Color(0xFFFFF3A0));
    }
    for (var i = 0; i < 3; i++) {
      final x = low.left + low.width * (.2 + i * .3), y = low.top - h * .01;
      c.drawCircle(Offset(x, y), w * .035, Paint()..color = const Color(0xFFE0243C));
      c.drawCircle(Offset(x - 2, y - 2), w * .01, Paint()..color = Colors.white70);
    }
  }

  @override
  bool shouldRepaint(CakePainter o) => true;
}

class GiftPainter extends CustomPainter {
  final Animation<double> a;
  final Color body, ribbon;
  GiftPainter(this.a, this.body, this.ribbon) : super(repaint: a);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final bob = sin(a.value * 2 * pi) * h * .012;
    final dark = Color.lerp(ribbon, Colors.black, .25) ?? ribbon;
    final light = Color.lerp(body, Colors.white, .22) ?? body;
    c.drawOval(Rect.fromLTWH(w * .08, h * .9, w * .84, h * .09), Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    final bodyR = Rect.fromLTWH(w * .12, h * .46 + bob, w * .76, h * .45);
    c.drawRRect(RRect.fromRectAndRadius(bodyR, Radius.circular(w * .04)), Paint()..shader = LinearGradient(colors: [Color.lerp(body, Colors.black, .25) ?? body, body, Color.lerp(body, Colors.black, .2) ?? body]).createShader(bodyR));
    final lidR = Rect.fromLTWH(w * .06, h * .34 + bob, w * .88, h * .16);
    c.drawRRect(RRect.fromRectAndRadius(lidR, Radius.circular(w * .04)), Paint()..shader = LinearGradient(colors: [body, light, body]).createShader(lidR));
    c.drawRect(Rect.fromLTWH(w * .44, h * .34 + bob, w * .12, h * .57), Paint()..color = ribbon);
    c.drawRect(Rect.fromLTWH(w * .44, h * .34 + bob, w * .035, h * .57), Paint()..color = Colors.white24);
    c.drawRect(Rect.fromLTWH(w * .06, h * .405 + bob, w * .88, h * .035), Paint()..color = ribbon.withOpacity(.85));
    final cx = w * .5, cy = h * .34 + bob, sw = sin(a.value * 2 * pi) * .05;
    for (final sign in [-1.0, 1.0]) {
      c.save();
      c.translate(cx, cy);
      c.rotate(sign * (.5 + sw));
      final loop = Rect.fromCenter(center: Offset(sign * w * .13, -h * .06), width: w * .27, height: h * .16);
      c.drawOval(loop, Paint()..color = ribbon);
      c.drawOval(loop.deflate(w * .03), Paint()..color = dark);
      c.restore();
    }
    c.drawCircle(Offset(cx, cy - h * .012), w * .055, Paint()..color = dark);
    c.drawCircle(Offset(cx - w * .012, cy - h * .024), w * .015, Paint()..color = Colors.white54);
  }
  @override
  bool shouldRepaint(GiftPainter o) => true;
}

class BuntingPainter extends CustomPainter {
  static const cols = [Color(0xFFFF5C8A), Color(0xFFFFC94D), Color(0xFF5DF2FF), Color(0xFF9B5CFF), Color(0xFF3EE0A0)];
  @override
  void paint(Canvas c, Size s) {
    final path = Path()..moveTo(0, 0)..quadraticBezierTo(s.width / 2, 20, s.width, 0);
    c.drawPath(path, Paint()..color = Colors.white54..style = PaintingStyle.stroke..strokeWidth = 1.5);
    const n = 12;
    for (var i = 0; i < n; i++) {
      final t = (i + .5) / n, x = s.width * t, y = 20 * t * (1 - t) * 2;
      c.drawPath(Path()..moveTo(x - 9, y)..lineTo(x + 9, y)..lineTo(x, y + 16)..close(), Paint()..color = cols[i % cols.length]);
    }
  }
  @override
  bool shouldRepaint(BuntingPainter o) => false;
}

class BalloonPainter extends CustomPainter {
  final Animation<double> a;
  BalloonPainter(this.a) : super(repaint: a);
  static const cols = [Color(0xFFFF5C8A), Color(0xFFFFC94D), Color(0xFF5DF2FF), Color(0xFF9B5CFF), Color(0xFF3EE0A0)];
  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < 9; i++) {
      final prog = (a.value * (1 + i % 3) + i * .113) % 1.0;
      final x = s.width * ((i * .137 + .06) % 1.0) + sin(a.value * 6.283 * 2 + i) * 10;
      final y = s.height + 70 - prog * (s.height + 170);
      final col = cols[i % 5];
      final rc = Rect.fromCenter(center: Offset(x, y), width: 44, height: 56);
      c.drawPath(Path()..moveTo(x, y + 28)..quadraticBezierTo(x + 8, y + 55, x - 4, y + 90), Paint()..color = Colors.white30..style = PaintingStyle.stroke..strokeWidth = 1.2);
      c.drawOval(rc, Paint()..shader = RadialGradient(center: const Alignment(-.4, -.5), colors: [Colors.white.withOpacity(.9), col, col.withOpacity(.75)], stops: const [0, .3, 1]).createShader(rc));
      c.drawPath(Path()..moveTo(x, y + 27)..lineTo(x - 5, y + 35)..lineTo(x + 5, y + 35)..close(), Paint()..color = col);
    }
  }
  @override
  bool shouldRepaint(BalloonPainter o) => true;
}

class RaysPainter extends CustomPainter {
  final Animation<double> a;
  RaysPainter(this.a) : super(repaint: a);
  @override
  void paint(Canvas c, Size s) {
    final ctr = Offset(s.width / 2, s.height * .38), r = max(s.width, s.height);
    final rot = a.value * 2 * pi;
    final paint = Paint()..color = Colors.white.withOpacity(.07);
    for (var i = 0; i < 12; i++) {
      final a0 = rot + i * 2 * pi / 12;
      c.drawPath(Path()..moveTo(ctr.dx, ctr.dy)..lineTo(ctr.dx + cos(a0) * r, ctr.dy + sin(a0) * r)..lineTo(ctr.dx + cos(a0 + pi / 12) * r, ctr.dy + sin(a0 + pi / 12) * r)..close(), paint);
    }
  }
  @override
  bool shouldRepaint(RaysPainter o) => true;
}

/// Fades + slides + scales its child in after [ms] milliseconds (element-by-element reveal).
class Reveal extends StatefulWidget {
  final int ms;
  final Widget child;
  const Reveal({super.key, required this.ms, required this.child});
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool on = false;
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer(Duration(milliseconds: widget.ms), () { if (mounted) setState(() => on = true); });
  }
  @override
  void dispose() { t?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: on ? 1 : 0, duration: const Duration(milliseconds: 500), curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: on ? Offset.zero : const Offset(0, .2), duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic,
          child: AnimatedScale(scale: on ? 1 : .92, duration: const Duration(milliseconds: 550), curve: Curves.easeOutBack, child: on ? widget.child : const SizedBox.shrink()),
        ),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  late final AnimationController ac = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  late final AnimationController bc = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  final ps = <P>[];
  final done = <int>{};
  final hintLetters = <int, int>{};
  final hintLogs = <HintLog>[];
  HintLog? pending;
  HintLog? award;
  late Cw cw;
  int s = 0, idx = 0, gems = 0, hintsLeft = kMaxHints, shake = 0, gainKey = 0;
  int wrongTotal = 0, bestStreak = 0, challengeIdx = -1, jp = 0, streak = 0;
  String cur = '', msg = '';
  Timer? tm;
  bool wrong = false, lock = false;
  String? pk;
  final sw = Stopwatch();
  double get k => (MediaQuery.of(context).size.width / 400).clamp(1.0, 1.6).toDouble();

  String cap(String n) => n[0] + n.substring(1).toLowerCase();
  String tagOf(int i) => kHandles[kData[i][0]] ?? cap(kData[i][0]);
  int pre(int i) => hintLetters[i] ?? 0;
  String mmss(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  void resetCur() {
    if (done.contains(idx)) { cur = ''; return; }
    cur = kData[idx][0].substring(0, pre(idx));
  }

  String get rules =>
      '1. Each of the ${kData.length} questions was sent by one of your friends. The answer is the NAME of the friend who asked it - not the answer to the question.\n\n'
      '2. Answer in any order: tap a number, tap a tile in the grid, or use the arrows.\n\n'
      '3. Type the name. It is checked automatically when all letters are filled.\n\n'
      '4. You get only $kMaxHints hints in the whole game. Tap Hint and the game picks a random question for you. Answer that question correctly and one letter of another question is revealed as your hint. Can’t answer it? You can give up, but that hint is lost.\n\n'
      '5. Every correct name gives you $kCorrectGems 💎. A wrong answer costs $kWrongPenalty 💎 and a hint costs $kHintCost 💎.\n\n'
      '6. At the end you get your Journey: score, wrong answers, hints used and which questions they were for. Screenshot the pages and post them on X by quoting the @HBDARMAAN puzzle post, tagging your friends.';

  void showRules() => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: violet,
          title: const Text('Game Rules', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(child: Text(rules, style: const TextStyle(height: 1.4))),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );

  void showHintIntro(int q) => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: violet,
          title: const Text('💡 Hint Challenge', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            gift(90, red, gold),
            const SizedBox(height: 8),
            Text('Question ${q + 1} has been selected for you.\n\nAnswer it correctly - as soon as you do, one letter of another question will be revealed as your hint!\n\nDon’t know it? You can give up - but this hint will be lost.', textAlign: TextAlign.center, style: const TextStyle(height: 1.4)),
          ]),
          actions: [
            TextButton(onPressed: () { Navigator.pop(context); giveUpHint(); }, child: const Text('GIVE UP HINT')),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("LET'S GO")),
          ],
        ),
      );

  void showHintReveal(HintLog l) => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: violet,
          title: const Text('🎁 Hint unlocked!', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            gift(90, blue, pink),
            const SizedBox(height: 8),
            Text('Question ${l.reveal + 1}: the name starts with', textAlign: TextAlign.center, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 6),
            outlined(l.letters, size: 44),
            const SizedBox(height: 6),
            Text(kData[l.reveal][1], textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Colors.white70)),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
        ),
      );

  @override
  void initState() {
    super.initState();
    final r = Random(1);
    for (var i = 0; i < 40; i++) {
      ps.add(P(amb: true, x: r.nextDouble() * 400, y: r.nextDouble() * 800, r: r.nextDouble() * 2 + .5, v: r.nextDouble() * .3 + .1));
    }
  }

  @override
  void dispose() { tm?.cancel(); ac.dispose(); bc.dispose(); super.dispose(); }

  void burst() {
    final sz = MediaQuery.of(context).size, r = Random();
    for (var i = 0; i < 110; i++) {
      final a = r.nextDouble() * 2 * pi, sp = r.nextDouble() * 7 + 2;
      ps.add(P(amb: false, x: sz.width / 2, y: sz.height * .4, vx: cos(a) * sp, vy: sin(a) * sp - 3, r: r.nextDouble() * 4 + 2, h: r.nextDouble() * 360));
    }
  }

  void firework(double x, double y) {
    final r = Random(), hue = r.nextDouble() * 360;
    for (var i = 0; i < 70; i++) {
      final a = 2 * pi * i / 70, sp = r.nextDouble() * 4 + 2.5;
      ps.add(P(amb: false, spark: true, x: x, y: y, vx: cos(a) * sp, vy: sin(a) * sp, r: 4, h: hue + r.nextDouble() * 40));
    }
  }

  void fireworks() {
    final sz = MediaQuery.of(context).size, r = Random();
    for (var i = 0; i < 6; i++) {
      Future.delayed(Duration(milliseconds: i * 420), () {
        if (mounted) firework(sz.width * (.15 + r.nextDouble() * .7), sz.height * (.1 + r.nextDouble() * .35));
      });
    }
  }

  void start() {
    Cw? g;
    var seed = 7;
    do { g = buildCw(kData.map((e) => e[0]).toList(), seed++); } while (g == null && seed < 3000);
    cw = g!;
    tm?.cancel(); done.clear(); hintLetters.clear(); hintLogs.clear(); pending = null; award = null;
    idx = 0; gems = 0; hintsLeft = kMaxHints; gainKey = 0; streak = 0; bestStreak = 0; wrongTotal = 0; challengeIdx = -1; jp = 0;
    wrong = false; cur = ''; msg = ''; lock = false;
    sw..reset()..start();
    setState(() => s = 3);
  }

  void go(int n) { HapticFeedback.selectionClick(); setState(() => s = n); }

  void celebrate() {
    go(5);
    burst();
    fireworks();
  }

  int nextOpen(int from, int dir) {
    for (var k = 1; k <= kData.length; k++) {
      final i = (from + dir * k) % kData.length;
      final j = i < 0 ? i + kData.length : i;
      if (!done.contains(j)) return j;
    }
    return from;
  }

  void step(int dir) => select((idx + dir + kData.length) % kData.length);

  void select(int i) {
    if (lock || i == idx) return;
    if (challengeIdx >= 0 && i != challengeIdx) {
      setState(() => msg = 'Answer Q${challengeIdx + 1} first - or tap the 🔒 button to give up the hint');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() { idx = i; resetCur(); msg = done.contains(i) ? 'Already solved ✅' : ''; });
  }

  void tapCell(String k) {
    final ws = cw.pl.where((q) => q.keys.contains(k)).toList();
    if (ws.isEmpty) return;
    select(ws.firstWhere((q) => q.i != idx, orElse: () => ws.first).i);
  }

  void key(String k) {
    if (lock || done.contains(idx)) return;
    final a = kData[idx][0];
    if (k == '⌫') { if (cur.length > pre(idx)) cur = cur.substring(0, cur.length - 1); }
    else if (cur.length < a.length) { cur += k; }
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
    setState(() {});
    if (cur.length == a.length) check();
  }

  void finishWord() {
    done.add(idx);
    gems += kCorrectGems; gainKey++;
    lock = true;
    Future.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      final aw = award;
      award = null;
      final over = done.length >= kData.length;
      setState(() {
        lock = false; msg = '';
        if (over) {
          s = 4; jp = 0; sw.stop(); burst();
        } else {
          idx = aw != null ? aw.reveal : nextOpen(idx, 1);
          resetCur();
        }
      });
      if (aw != null && !over) showHintReveal(aw);
    });
  }

  void grantHint() {
    final log = pending;
    if (log == null) return;
    log.gave = cur;
    final pool = [for (var i = 0; i < kData.length; i++) if (!done.contains(i) && i != idx) i];
    challengeIdx = -1; pending = null;
    if (pool.isEmpty) return;
    final b = pool[Random().nextInt(pool.length)];
    final n = min(kData[b][0].length - 1, pre(b) + 1);
    hintLetters[b] = n;
    log.reveal = b; log.letters = kData[b][0].substring(0, n);
    hintLogs.add(log);
    award = log;
  }

  void check() {
    if (cur == kData[idx][0]) {
      msg = 'Correct! 🎉'; streak++; bestStreak = max(bestStreak, streak);
      HapticFeedback.heavyImpact(); burst();
      if (challengeIdx == idx) grantHint();
      finishWord();
    } else {
      shake++; wrong = true; streak = 0; wrongTotal++;
      gems = max(0, gems - kWrongPenalty);
      if (challengeIdx == idx) pending?.tries++;
      msg = 'Nope - think about who would ask that 🤔 (-$kWrongPenalty 💎)';
      HapticFeedback.vibrate();
      Future.delayed(const Duration(milliseconds: 700), () { if (mounted) setState(() { wrong = false; if (!lock) resetCur(); }); });
    }
    setState(() {});
  }

  void hint() {
    if (lock) return;
    if (challengeIdx >= 0) { showHintIntro(challengeIdx); return; }
    if (hintsLeft <= 0) { setState(() => msg = 'No hints left!'); return; }
    final pool = [for (var i = 0; i < kData.length; i++) if (!done.contains(i)) i];
    if (pool.length < 2) { setState(() => msg = 'Hints need at least 2 unsolved questions'); return; }
    final r = Random();
    final target = pool[r.nextInt(pool.length)];
    hintsLeft--; gems = max(0, gems - kHintCost);
    lock = true; cur = ''; msg = 'Picking a question for your hint... 🎲';
    HapticFeedback.mediumImpact();
    var n = 0;
    tm?.cancel();
    tm = Timer.periodic(const Duration(milliseconds: 130), (t) {
      n++;
      if (!mounted) { t.cancel(); return; }
      if (n < 12) {
        setState(() => idx = pool[r.nextInt(pool.length)]);
        HapticFeedback.selectionClick();
      } else {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          idx = target; resetCur(); lock = false;
          challengeIdx = target; pending = HintLog(target);
          msg = '💡 Answer this question to unlock your hint!';
        });
        showHintIntro(target);
      }
    });
    setState(() {});
  }

  void giveUpHint() {
    final log = pending;
    if (log == null) return;
    log.gaveUp = true;
    hintLogs.add(log);
    pending = null; challengeIdx = -1; award = null;
    setState(() { msg = 'Hint given up - it is lost 😔'; resetCur(); });
  }

  List<String> hintTags() => hintLogs.where((l) => l.reveal >= 0).map((l) => tagOf(l.reveal)).toSet().toList();

  String tweetText() {
    final b = StringBuffer()
      ..writeln('I finished the WHO ASKED THAT? birthday puzzle 🎂🎉')
      ..writeln('💎 $gems/${kData.length * kCorrectGems} · ❌ $wrongTotal wrong · 💡 ${hintLogs.length}/$kMaxHints hints · ⏱ ${mmss(sw.elapsed)}');
    if (hintLogs.isEmpty) {
      b.writeln('No hints needed - I know my friends! 😎');
    } else if (hintTags().isEmpty) {
      b.writeln('Tried hints but could not unlock them 😅');
    } else {
      b.writeln('Needed hints for: ${hintTags().join(' ')}');
    }
    b.write('#WhoAskedThat #HBDArmaan');
    return b.toString();
  }

  void copyTweet() {
    Clipboard.setData(ClipboardData(text: tweetText()));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tweet text copied! 📋')));
  }

  // ---------- reusable bits ----------
  Widget avatar(double size, {double ring = 5}) => Container(
        width: size, height: size, padding: EdgeInsets.all(ring),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(colors: [gold, Color(0xFFFF8BD8), keyC, cyan, gold]),
          boxShadow: [BoxShadow(color: gold.withOpacity(.55), blurRadius: size / 4)],
        ),
        child: ClipOval(child: Image.memory(_photo, fit: BoxFit.cover, gaplessPlayback: true)),
      );

  Widget cake(double size) => SizedBox(width: size, height: size, child: CustomPaint(painter: CakePainter(ac)));

  Widget gift(double size, Color body, Color ribbon) => SizedBox(width: size, height: size, child: CustomPaint(painter: GiftPainter(ac, body, ribbon)));

  Widget toast() => gainKey == 0
      ? const SizedBox.shrink()
      : Positioned.fill(
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(gainKey), tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 1100),
              builder: (c, v, _) => Opacity(opacity: (1 - v).clamp(0.0, 1.0).toDouble(), child: Transform.translate(offset: Offset(0, -90 * v), child: Center(child: outlined(streak >= 2 ? '+$kCorrectGems 💎\n🔥 $streak in a row!' : '+$kCorrectGems 💎', size: 38)))),
            ),
          ),
        );

  Widget outlined(String t, {double size = 38, Color fill = yellow}) {
    final st = TextStyle(fontSize: size, fontWeight: FontWeight.w900, height: 1.05);
    return Stack(alignment: Alignment.center, children: [
      Text(t, textAlign: TextAlign.center, style: st.copyWith(foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = size / 6..strokeJoin = StrokeJoin.round..color = const Color(0xFF8A4500))),
      Text(t, textAlign: TextAlign.center, style: st.copyWith(color: fill)),
    ]);
  }

  Widget circ(IconData ic, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          width: 46, height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3EE0A0), green]), border: Border.all(color: Colors.white.withOpacity(.85), width: 2), boxShadow: const [BoxShadow(color: greenD, offset: Offset(0, 3))]),
          child: Icon(ic, color: Colors.white, size: 26),
        ),
      );

  Widget pill(String e, String t) => Container(
        height: 30, padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.black.withOpacity(.35), borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Text(e), const SizedBox(width: 8), Text(t, style: const TextStyle(fontWeight: FontWeight.w800))]),
      );

  Widget btn(String t, VoidCallback f, {bool sec = false}) => GestureDetector(
        onTap: f,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: sec ? 22 : 44, vertical: sec ? 10 : 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sec ? const [Color(0xFF8B5CF6), keyC] : const [Color(0xFF3EE0A0), green]),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(.8), width: 2),
            boxShadow: [BoxShadow(color: sec ? keyD : greenD, offset: const Offset(0, 4))],
          ),
          child: Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: sec ? 14 : 20, color: Colors.white, shadows: const [Shadow(color: Colors.black38, offset: Offset(0, 2))])),
        ),
      );

  Widget card(Widget c) => Container(
        width: double.infinity, padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: violet, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF5B49D6), width: 2), boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 5))]),
        child: c,
      );

  Widget center(List<Widget> c) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [for (final w in c) Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: w)]),
        ),
      );

  Widget giftRow(double sz) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
        gift(sz * .58, red, gold),
        const SizedBox(width: 4),
        cake(sz),
        const SizedBox(width: 4),
        gift(sz * .5, blue, pink),
      ]);

  Widget statRow(String e, String label, Widget value) => Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: violet, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF5B49D6), width: 2), boxShadow: const [BoxShadow(color: Colors.black38, offset: Offset(0, 4))]),
        child: Row(children: [
          Text(e, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15, color: Colors.white70))),
          value,
        ]),
      );

  Widget countUp(int v, String suffix) => TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: v), duration: const Duration(milliseconds: 900),
        builder: (c, x, _) => Text('$x$suffix', style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)),
      );

  Widget hintCard(int i) {
    final l = hintLogs[i];
    if (l.gaveUp) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Reveal(
          ms: 400 + i * 2700,
          child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Reveal(ms: 150, child: Text('💡 Hint ${i + 1} - given up', style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.w900))),
            const SizedBox(height: 8),
            Reveal(ms: 650, child: Text('Armaan couldn’t answer Q${l.ask + 1}: ${kData[l.ask][1]}', style: const TextStyle(height: 1.3, fontSize: 14))),
            const SizedBox(height: 6),
            Reveal(ms: 1250, child: const Text('The hint was lost 😔', style: TextStyle(color: yellow, fontWeight: FontWeight.w800))),
          ])),
        ),
      );
    }
    final tr = l.tries == 0 ? '' : '   (${l.tries} wrong attempt${l.tries == 1 ? "" : "s"} first)';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Reveal(
        ms: 400 + i * 2700,
        child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Reveal(ms: 150, child: Text('💡 Hint ${i + 1}', style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.w900))),
          const SizedBox(height: 8),
          Reveal(
            ms: 650,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('To unlock it, Armaan answered', style: TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 2),
              Text('Q${l.ask + 1}. ${kData[l.ask][1]}', style: const TextStyle(height: 1.3, fontSize: 14)),
            ]),
          ),
          const SizedBox(height: 6),
          Reveal(ms: 1250, child: Text('Armaan’s answer: ${cap(l.gave)} ✅$tr', style: const TextStyle(color: yellow, fontWeight: FontWeight.w800))),
          const SizedBox(height: 10),
          Reveal(
            ms: 1900,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: blue.withOpacity(.18), borderRadius: BorderRadius.circular(14), border: Border.all(color: blue.withOpacity(.6))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('🎁 Hint revealed for Q${l.reveal + 1}', style: const TextStyle(color: cyan, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(kData[l.reveal][1], style: const TextStyle(height: 1.3, fontSize: 13)),
                const SizedBox(height: 4),
                Text('Name starts with “${l.letters}” · Asked by ${cap(kData[l.reveal][0])}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ]),
            ),
          ),
        ])),
      ),
    );
  }

  Widget journey() {
    final total = kData.length * kCorrectGems;
    final stars = gems >= total * .9 ? 3 : gems >= total * .7 ? 2 : 1;
    final tags = hintTags();
    List<Widget> kids;
    if (jp == 0) {
      kids = [
        Reveal(ms: 0, child: avatar(110)),
        const SizedBox(height: 10),
        Reveal(ms: 450, child: outlined('YOUR JOURNEY', size: 34)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < 3; i++) Reveal(ms: 1000 + i * 450, child: Icon(Icons.star_rounded, size: i == 1 ? 84.0 : 64.0, color: i < stars ? gold : Colors.white24)),
        ]),
        const SizedBox(height: 10),
        Reveal(
          ms: 2500,
          child: card(Column(children: [
            const Text('Final score', style: TextStyle(color: Colors.white60)),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: gems), duration: const Duration(milliseconds: 1200),
              builder: (c, v, _) => Text('💎 $v / $total', style: const TextStyle(color: gold, fontSize: 38, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 6),
            Text(gems >= total * .9 ? 'Legend! You know your friends 👑' : gems >= total * .7 ? 'Not bad, Armaan! 😎' : 'Time to hang out more 😅', style: const TextStyle(color: Colors.white70)),
          ])),
        ),
        const SizedBox(height: 14),
        Reveal(ms: 3300, child: giftRow(120)),
      ];
    } else if (jp == 1) {
      kids = [
        Reveal(ms: 0, child: outlined('THE NUMBERS', size: 34)),
        const SizedBox(height: 10),
        Reveal(ms: 500, child: statRow('✅', 'Questions solved', countUp(done.length, ' / ${kData.length}'))),
        Reveal(ms: 1150, child: statRow('❌', 'Wrong answers', countUp(wrongTotal, ''))),
        Reveal(ms: 1800, child: statRow('💡', 'Hints used', countUp(hintLogs.length, ' / $kMaxHints'))),
        Reveal(ms: 2450, child: statRow('🔥', 'Best streak', countUp(bestStreak, ''))),
        Reveal(ms: 3100, child: statRow('⏱', 'Time taken', Text(mmss(sw.elapsed), style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)))),
      ];
    } else if (jp == 2) {
      kids = [
        Reveal(ms: 0, child: outlined('HINT JOURNEY', size: 34)),
        const SizedBox(height: 10),
        if (hintLogs.isEmpty) Reveal(ms: 600, child: card(const Text('No hints used - you knew every friend! 🏆', textAlign: TextAlign.center, style: TextStyle(color: gold, fontWeight: FontWeight.w800, fontSize: 16)))),
        for (var i = 0; i < hintLogs.length; i++) hintCard(i),
      ];
    } else {
      kids = [
        Reveal(ms: 0, child: outlined('SHARE IT!', size: 34)),
        const SizedBox(height: 12),
        Reveal(
          ms: 500,
          child: card(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('📥 Download the images', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 16)),
            SizedBox(height: 4),
            Text('Take a screenshot of every journey page (use BACK / NEXT to move between them).', style: TextStyle(color: Colors.white70, height: 1.35)),
          ])),
        ),
        const SizedBox(height: 10),
        Reveal(
          ms: 1100,
          child: card(const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('🐦 Post it on X', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 16)),
            SizedBox(height: 4),
            Text('Quote the @HBDARMAAN puzzle post and attach your screenshots.', style: TextStyle(color: Colors.white70, height: 1.35)),
          ])),
        ),
        const SizedBox(height: 10),
        if (tags.isNotEmpty)
          Reveal(
            ms: 1700,
            child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('🏷 Tag the friends you needed hints for', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in tags) Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: blue.withOpacity(.25), borderRadius: BorderRadius.circular(20), border: Border.all(color: blue)), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800))),
              ]),
            ])),
          ),
        const SizedBox(height: 10),
        Reveal(
          ms: 2300,
          child: card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tweet text', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 4),
            Text(tweetText(), style: const TextStyle(height: 1.4, fontSize: 13.5)),
          ])),
        ),
        const SizedBox(height: 14),
        Reveal(ms: 2800, child: btn('📋 COPY TWEET TEXT', copyTweet, sec: true)),
        const SizedBox(height: 14),
        Reveal(ms: 3200, child: btn('🎁 SURPRISE', celebrate)),
        const SizedBox(height: 14),
        Reveal(ms: 3500, child: btn('PLAY AGAIN', start, sec: true)),
      ];
    }
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: SingleChildScrollView(key: ValueKey('jp$jp'), padding: const EdgeInsets.fromLTRB(20, 16, 20, 8), child: Column(children: kids)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < 4; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 4), width: i == jp ? 24 : 8, height: 8,
                      decoration: BoxDecoration(color: i == jp ? gold : Colors.white30, borderRadius: BorderRadius.circular(4)),
                    ),
                ]),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  if (jp > 0) btn('◀ BACK', () => setState(() => jp--), sec: true) else const SizedBox(width: 90),
                  if (jp < 3) btn('NEXT ▶', () => setState(() => jp++)) else const SizedBox(width: 90),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget screen() {
    switch (s) {
      case 0:
        return Stack(children: [
          center([
            avatar(150 * k),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 900), curve: Curves.elasticOut,
              builder: (c, v, w) => Transform.scale(scale: v, child: w),
              child: outlined('WHO ASKED\nTHAT?', size: 46 * k),
            ),
            Text("ARMAAN'S BIRTHDAY SPECIAL", style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 13 * k)),
            Text('You know your friends. But do you know them well enough?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 14 * k)),
            giftRow(130 * k),
            AnimatedBuilder(animation: ac, builder: (c, _) => Transform.scale(scale: 1 + .05 * sin(ac.value * 2 * pi), child: btn('PLAY', () => go(1)))),
            const SizedBox(height: 24),
          ]),
          Positioned(
            left: 0, right: 0, bottom: 14,
            child: SafeArea(top: false, child: Text('Designed & Developed by Tahir', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12 * k, letterSpacing: 1.2, fontWeight: FontWeight.w600))),
          ),
        ]);
      case 1:
        return center([
          card(Column(children: [
            avatar(96),
            const SizedBox(height: 8),
            const Text('Happy Birthday, Armaan!', style: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            const Text('Your Twitter/X friends each sent you one personal, funny or tricky question. Can you work out who asked what?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.5)),
          ])),
          giftRow(110),
          btn('NEXT', () => go(2)),
        ]);
      case 2:
        return center([
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Game Rules', style: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(rules, style: const TextStyle(color: Colors.white70, height: 1.35, fontSize: 14)),
          ])),
          btn("LET'S GO", start),
        ]);
      case 3:
        return game();
      case 4:
        return journey();
      default:
        return center([
          avatar(130 * k),
          giftRow(150 * k),
          outlined('HAPPY\nBIRTHDAY\nARMAAN!', size: 42 * k),
          const Text('From all your X friends 💜', style: TextStyle(color: gold, fontWeight: FontWeight.w800)),
          btn('MORE FIREWORKS 🎆', () { fireworks(); burst(); }, sec: true),
          btn('PLAY AGAIN', start),
        ]);
    }
  }

  // ---------- game screen ----------
  Widget gridView(Placed p) {
    final keys = cw.cells.keys.map((e) => e.split(',').map(int.parse).toList()).toList();
    final r0 = keys.map((e) => e[0]).reduce(min), r1 = keys.map((e) => e[0]).reduce(max);
    final c0 = keys.map((e) => e[1]).reduce(min), c1 = keys.map((e) => e[1]).reduce(max);
    final dk = <String>{for (final q in cw.pl) if (done.contains(q.i)) ...q.keys};
    final num = <String, int>{for (final q in cw.pl) q.keys.first: q.i + 1};
    final hintCells = <String, String>{};
    for (final q in cw.pl) {
      final n = pre(q.i);
      if (n > 0 && !done.contains(q.i)) {
        for (var j = 0; j < n; j++) { hintCells[q.keys[j]] = kData[q.i][0][j]; }
      }
    }
    const sz = 44.0;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var r = r0; r <= r1; r++)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var c = c0; c <= c1; c++)
            Builder(builder: (_) {
              final k = '$r,$c';
              final ch = cw.cells[k];
              if (ch == null) return const SizedBox(width: sz, height: sz);
              final ai = p.keys.indexOf(k);
              final d = dk.contains(k), a = ai >= 0;
              final hl = hintCells[k];
              final ih = hl != null && !d;
              final letter = d ? ch : (hl ?? (a && ai < cur.length ? cur[ai] : ''));
              final colors = ih ? const [Color(0xFF9AD7FF), blue] : d ? const [Color(0xFF58E8B0), green] : a ? (wrong ? const [Color(0xFFFF9A9A), Color(0xFFE2434B)] : const [Color(0xFFFFDD55), Color(0xFFFFAE1F)]) : const [Color(0xFFFFF1E8), cream];
              final edge = ih ? blueD : d ? greenD : a ? (wrong ? const Color(0xFF9E1F28) : const Color(0xFFD9650F)) : creamD;
              return GestureDetector(onTap: () => tapCell(k), child: TweenAnimationBuilder<double>(
                key: ValueKey('t$k$d'), tween: Tween(begin: d ? .6 : 1, end: 1), duration: const Duration(milliseconds: 650), curve: Curves.elasticOut,
                builder: (c, v, w) => Transform.scale(scale: v, child: w),
                child: Container(
                width: sz - 5, height: sz - 5, margin: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
                  borderRadius: BorderRadius.circular(7),
                  border: a && !d && ai == cur.length ? Border.all(color: cyan, width: 2.5) : null,
                  boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))],
                ),
                child: Stack(children: [
                  Positioned(
                    left: 2, right: 2, top: 2, height: 12,
                    child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withOpacity(.45), Colors.white.withOpacity(0)]))),
                  ),
                  if (num[k] != null) Positioned(left: 3, top: 1, child: Text('${num[k]}', style: const TextStyle(fontSize: 9, color: ink, fontWeight: FontWeight.w800))),
                  Center(child: AnimatedSwitcher(duration: const Duration(milliseconds: 160), transitionBuilder: (w, an) => ScaleTransition(scale: an, child: w), child: Text(letter, key: ValueKey('$k$letter'), style: const TextStyle(color: ink, fontWeight: FontWeight.w900, fontSize: 24)))),
                ]),
              )));
            }),
        ]),
    ]);
  }

  Widget keyBtn(String k) {
    final dn = pk == k;
    return Expanded(
      child: GestureDetector(
        onTapDown: (_) => setState(() => pk = k),
        onTapUp: (_) => setState(() => pk = null),
        onTapCancel: () => setState(() => pk = null),
        onTap: () => key(k),
        child: Container(
          height: 46, margin: EdgeInsets.fromLTRB(2.5, dn ? 6 : 3, 2.5, dn ? 3 : 6), alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: dn ? const [Color(0xFFA06BFF), Color(0xFF8445EE)] : const [Color(0xFF9A5CFF), Color(0xFF8445EE), keyC], stops: dn ? null : const [0, .45, 1]),
            borderRadius: BorderRadius.circular(9), boxShadow: [BoxShadow(color: keyD, offset: Offset(0, dn ? 1 : 4))],
          ),
          child: k == '⌫' ? const Icon(Icons.backspace_rounded, color: yellow, size: 22) : Text(k, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
        ),
      ),
    );
  }

  Widget game() {
    final a = kData[idx][0];
    final p = cw.pl.firstWhere((q) => q.i == idx);
    const rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM⌫'];
    final top = MediaQuery.of(context).padding.top, bot = MediaQuery.of(context).padding.bottom;
    final locked = challengeIdx >= 0;
    return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: Column(children: [
      Container(
        padding: EdgeInsets.fromLTRB(14, top + 8, 14, 12),
        decoration: const BoxDecoration(color: red, borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)), border: Border(bottom: BorderSide(color: gold, width: 3)), boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)]),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            circ(Icons.arrow_back_ios_new_rounded, () => go(0)),
            Row(children: [TweenAnimationBuilder<int>(tween: IntTween(begin: 0, end: gems), duration: const Duration(milliseconds: 700), builder: (c, v, _) => pill('💎', '$v')), const SizedBox(width: 10), pill('💡', '$hintsLeft')]),
            circ(Icons.menu_rounded, () => showDialog(context: context, builder: (_) => SimpleDialog(backgroundColor: violet, title: const Text('Menu'), children: [
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); start(); }, child: const Text('Restart game')),
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); showRules(); }, child: const Text('Rules')),
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); go(0); }, child: const Text('Home')),
                ]))),
          ]),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [avatar(36, ring: 2), const SizedBox(width: 8), outlined('Who Asked That?', size: 24)]),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: done.length / kData.length, minHeight: 8, color: gold, backgroundColor: Colors.black26)),
        ]),
      ),
      SizedBox(width: double.infinity, height: 26, child: CustomPaint(painter: BuntingPainter())),
      Expanded(
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 0),
          decoration: BoxDecoration(color: Colors.black.withOpacity(.18), borderRadius: const BorderRadius.vertical(top: Radius.circular(18)), border: Border.all(color: const Color(0xFF6F8CFF).withOpacity(.5))),
          child: Stack(children: [Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(shake), tween: Tween(begin: shake == 0 ? 1 : 0, end: 1), duration: const Duration(milliseconds: 400),
              builder: (c, t, w) => Transform.translate(offset: Offset(sin(t * pi * 6) * 8 * (1 - t), 0), child: w),
              child: FittedBox(child: Padding(padding: const EdgeInsets.all(10), child: gridView(p))),
            ),
          ), toast()]),
        ),
      ),
      Container(
        height: 46, color: const Color(0xFF2A1F94),
        child: ListView.builder(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7), itemCount: kData.length,
          itemBuilder: (_, i) => GestureDetector(
            onTap: () => select(i),
            child: Container(
              width: 32, margin: const EdgeInsets.symmetric(horizontal: 3), alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == idx ? yellow : done.contains(i) ? green : i == challengeIdx ? const Color(0xFFFF8A3D) : pre(i) > 0 ? blue : violet, shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.6), width: 1.5),
              ),
              child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: i == idx ? ink : Colors.white)),
            ),
          ),
        ),
      ),
      Container(
        color: const Color(0xFF2A1F94), padding: const EdgeInsets.only(bottom: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [AnimatedBuilder(animation: ac, builder: (c, _) => Transform.scale(scale: hintsLeft > 0 && !locked ? 1 + .03 * sin(ac.value * 2 * pi) : 1, child: btn(locked ? '🔒 ANSWER Q${challengeIdx + 1}' : '💡 HINT · $hintsLeft left', hint, sec: true)))]),
      ),
      Container(
        color: violet, padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
        child: Row(children: [
          IconButton(onPressed: () => step(-1), icon: const Icon(Icons.arrow_left_rounded, color: yellow, size: 46)),
          Expanded(child: Column(children: [
            Text('QUESTION ${idx + 1}/${kData.length} · ${a.length} letters · ${p.h ? "Across" : "Down"}', style: const TextStyle(color: gold, fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(kData[idx][1], textAlign: TextAlign.center, style: TextStyle(fontSize: kData[idx][1].length > 80 ? 14 : kData[idx][1].length > 50 ? 16 : 18, height: 1.25)),
            SizedBox(height: 18, child: Text(msg, style: const TextStyle(color: yellow, fontSize: 12, fontWeight: FontWeight.w700))),
          ])),
          IconButton(onPressed: () => step(1), icon: const Icon(Icons.arrow_right_rounded, color: yellow, size: 46)),
        ]),
      ),
      Container(
        color: const Color(0xFF3B1BA0), padding: EdgeInsets.fromLTRB(4, 6, 4, bot + 2),
        child: Column(children: [for (final r in rows) Row(children: [for (final k in r.split('')) keyBtn(k)])]),
      ),
    ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4B3AB8), Color(0xFF22135E)]))),
          IgnorePointer(child: Container(decoration: BoxDecoration(gradient: RadialGradient(radius: 1.15, colors: [Colors.transparent, Colors.black.withOpacity(.28)])))),
          if (s == 0 || s == 5) IgnorePointer(child: CustomPaint(painter: RaysPainter(bc), size: Size.infinite)),
          if (s != 3) IgnorePointer(child: CustomPaint(painter: BalloonPainter(bc), size: Size.infinite)),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            transitionBuilder: (w, an) => FadeTransition(opacity: an, child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, .04), end: Offset.zero).animate(an), child: w)),
            child: KeyedSubtree(key: ValueKey(s), child: screen()),
          ),
          IgnorePointer(child: CustomPaint(painter: Fx(ps, ac), size: Size.infinite)),
        ]),
      );
}

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'photo.dart';
import 'crossword.dart';

const yellow = Color(0xFFFFD43B), red = Color(0xFFE2434B), green = Color(0xFF1FC47A), greenD = Color(0xFF0E8F55);
const violet = Color(0xFF2B1D8A), keyC = Color(0xFF6A2DD6), keyD = Color(0xFF3F1699), ink = Color(0xFF3A1A8C);
final _photo = base64Decode(kPhotoB64);
const cream = Color(0xFFFFE9DC), creamD = Color(0xFFE79B86), gold = Color(0xFFFFC94D), cyan = Color(0xFF5DF2FF);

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
  bool amb;
  P({required this.amb, required this.x, required this.y, this.vx = 0, this.vy = 0, required this.r, this.v = 0, this.h = 0});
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
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height * .14)),
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: cols).createShader(r));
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
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, t = a.value;
    c.drawOval(Rect.fromLTWH(w * .02, h * .84, w * .96, h * .15), Paint()..color = const Color(0xFFCFC8F0));
    c.drawOval(Rect.fromLTWH(w * .06, h * .83, w * .88, h * .13), Paint()..color = Colors.white);
    final low = Rect.fromLTWH(w * .12, h * .50, w * .76, h * .35);
    tier(c, low, const [Color(0xFFFF8FB8), Color(0xFFD93A76)]);
    final rnd = Random(3);
    for (var i = 0; i < 18; i++) {
      final x = low.left + rnd.nextDouble() * low.width, y = low.top + low.height * (.45 + rnd.nextDouble() * .45);
      c.drawLine(Offset(x, y), Offset(x + 5, y + 2), Paint()..color = [Colors.white, gold, cyan, const Color(0xFF9B5CFF)][i % 4]..strokeWidth = 3..strokeCap = StrokeCap.round);
    }
    final up = Rect.fromLTWH(w * .26, h * .28, w * .48, h * .25);
    tier(c, up, const [Color(0xFF8A5236), Color(0xFF4F2616)]);
    for (var i = 0; i < 3; i++) {
      final x = up.left + up.width * (.22 + i * .28), base = up.top - 2, ch = h * .15;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - w * .02, base - ch, w * .04, ch), const Radius.circular(3)), Paint()..color = [const Color(0xFF5DF2FF), gold, const Color(0xFFFF8BD8)][i]);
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
  late Cw cw;
  int s = 0, idx = 0, gems = 0, hintsLeft = 5, lockedIdx = -1, shake = 0, gainKey = 0;
  String cur = '', msg = '';
  bool lock = false;
  String get rules =>
      '1. Each of the ${kData.length} questions was sent by one of your friends. The answer is the NAME of the friend who asked it - not the answer to the question.\n\n'
      '2. Answer in any order: tap a number, tap a tile in the grid, or use the arrows.\n\n'
      '3. Type the name. It is checked automatically when all letters are filled.\n\n'
      '4. You get only 5 hints in the whole game. First select a question, then tap Hint to reveal one letter of that name.\n\n'
      '5. Once you use a hint on a question, you must solve that question before moving to another.\n\n'
      '6. Every correct name gives you 100 💎.';

  void showRules() => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: violet,
          title: const Text('Game Rules', style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(child: Text(rules, style: const TextStyle(height: 1.4))),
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
  void dispose() { ac.dispose(); bc.dispose(); super.dispose(); }

  void burst() {
    final sz = MediaQuery.of(context).size, r = Random();
    for (var i = 0; i < 110; i++) {
      final a = r.nextDouble() * 2 * pi, sp = r.nextDouble() * 7 + 2;
      ps.add(P(amb: false, x: sz.width / 2, y: sz.height * .4, vx: cos(a) * sp, vy: sin(a) * sp - 3, r: r.nextDouble() * 4 + 2, h: r.nextDouble() * 360));
    }
  }

  void start() {
    Cw? g;
    var seed = 7;
    do { g = buildCw(kData.map((e) => e[0]).toList(), seed++); } while (g == null && seed < 3000);
    cw = g!;
    idx = 0; gems = 0; hintsLeft = 5; lockedIdx = -1; gainKey = 0; done.clear(); cur = ''; msg = ''; lock = false;
    setState(() => s = 3);
  }

  void go(int n) { HapticFeedback.selectionClick(); setState(() => s = n); }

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
    if (lockedIdx >= 0 && i != lockedIdx) { setState(() => msg = 'Finish this question first 🔒'); return; }
    HapticFeedback.selectionClick();
    setState(() { idx = i; cur = ''; msg = done.contains(i) ? 'Already solved ✅' : ''; });
  }

  void tapCell(String k) {
    final ws = cw.pl.where((q) => q.keys.contains(k)).toList();
    if (ws.isEmpty) return;
    select(ws.firstWhere((q) => q.i != idx, orElse: () => ws.first).i);
  }

  void key(String k) {
    if (lock || done.contains(idx)) return;
    final a = kData[idx][0];
    if (k == '⌫') { if (cur.isNotEmpty) cur = cur.substring(0, cur.length - 1); }
    else if (cur.length < a.length) { cur += k; }
    HapticFeedback.selectionClick();
    setState(() {});
    if (cur.length == a.length) check();
  }

  void finishWord(bool full) {
    done.add(idx); lockedIdx = -1; gems += 100; gainKey++;
    lock = true;
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      setState(() {
        lock = false; cur = ''; msg = '';
        if (done.length >= kData.length) { s = 4; burst(); } else { idx = nextOpen(idx, 1); }
      });
    });
  }

  void check() {
    if (cur == kData[idx][0]) {
      msg = 'Correct! 🎉';
      HapticFeedback.heavyImpact(); burst(); finishWord(false);
    } else {
      shake++; msg = 'Nope - think about who would ask that 🤔';
      HapticFeedback.vibrate();
      Future.delayed(const Duration(milliseconds: 700), () { if (mounted && !lock) setState(() => cur = ''); });
    }
    setState(() {});
  }

  void hint() {
    if (lock || done.contains(idx)) return;
    if (hintsLeft <= 0) { setState(() => msg = 'No hints left!'); return; }
    final a = kData[idx][0];
    var n = 0;
    while (n < cur.length && n < a.length && cur[n] == a[n]) { n++; }
    if (n >= a.length - 1) { setState(() => msg = 'Only one letter left - you got this!'); return; }
    cur = a.substring(0, n + 1);
    hintsLeft--; lockedIdx = idx;
    msg = 'Hint used 💡 Now solve this one!';
    HapticFeedback.mediumImpact();
    setState(() {});
  }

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

  Widget toast() => gainKey == 0
      ? const SizedBox.shrink()
      : Positioned.fill(
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(gainKey), tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 1100),
              builder: (c, v, _) => Opacity(opacity: (1 - v).clamp(0.0, 1.0).toDouble(), child: Transform.translate(offset: Offset(0, -90 * v), child: Center(child: outlined('+100 💎', size: 44)))),
            ),
          ),
        );

  // ---------- reusable bits ----------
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

  Widget screen() {
    switch (s) {
      case 0:
        return center([
          avatar(150),
          outlined('WHO ASKED\nTHAT?', size: 46),
          const Text("ARMAAN'S BIRTHDAY SPECIAL", style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 13)),
          const Text('You know your friends. But do you know them well enough?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
          cake(130),
          btn('PLAY', () => go(1)),
        ]);
      case 1:
        return center([
          card(Column(children: [
            avatar(96),
            const SizedBox(height: 8),
            Text('Happy Birthday, Armaan!', style: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.w900)),
            SizedBox(height: 10),
            Text('Your Twitter/X friends each sent you one personal, funny or tricky question. Can you work out who asked what?', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, height: 1.5)),
          ])),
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
        return center([
          outlined('ALL DONE!', size: 40),
          card(Column(children: [
            const Text('Your gems', style: TextStyle(color: Colors.white60)),
            Text('💎 $gems / ${kData.length * 100}', style: const TextStyle(color: gold, fontSize: 40, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(gems >= 900 ? 'Legend! You know your friends 👑' : gems >= 600 ? 'Not bad, Armaan! 😎' : 'Time to hang out more 😅', style: const TextStyle(color: Colors.white70)),
          ])),
          btn('🎁 SURPRISE', () { go(5); burst(); Future.delayed(const Duration(milliseconds: 800), () { if (mounted) burst(); }); }),
        ]);
      default:
        return center([
          avatar(130),
          cake(150),
          outlined('HAPPY\nBIRTHDAY\nARMAAN!', size: 42),
          const Text('From all your X friends 💜', style: TextStyle(color: gold, fontWeight: FontWeight.w800)),
          btn('MORE FIREWORKS 🎆', burst, sec: true),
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
              final letter = d ? ch : (a && ai < cur.length ? cur[ai] : '');
              final colors = d ? const [Color(0xFF58E8B0), green] : a ? const [Color(0xFFFFDD55), Color(0xFFFFAE1F)] : const [Color(0xFFFFF1E8), cream];
              final edge = d ? greenD : a ? const Color(0xFFD9650F) : creamD;
              return GestureDetector(onTap: () => tapCell(k), child: Container(
                width: sz - 5, height: sz - 5, margin: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
                  borderRadius: BorderRadius.circular(7),
                  border: a && !d && ai == cur.length ? Border.all(color: cyan, width: 2.5) : null,
                  boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))],
                ),
                child: Stack(children: [
                  if (num[k] != null) Positioned(left: 3, top: 1, child: Text('${num[k]}', style: const TextStyle(fontSize: 9, color: ink, fontWeight: FontWeight.w800))),
                  Center(child: AnimatedSwitcher(duration: const Duration(milliseconds: 160), transitionBuilder: (w, an) => ScaleTransition(scale: an, child: w), child: Text(letter, key: ValueKey('$k$letter'), style: const TextStyle(color: ink, fontWeight: FontWeight.w900, fontSize: 24)))),
                ]),
              ));
            }),
        ]),
    ]);
  }

  Widget keyBtn(String k) => Expanded(
        child: GestureDetector(
          onTap: () => key(k),
          child: Container(
            height: 46, margin: const EdgeInsets.fromLTRB(2.5, 3, 2.5, 6), alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8445EE), keyC]),
              borderRadius: BorderRadius.circular(9), boxShadow: const [BoxShadow(color: keyD, offset: Offset(0, 4))],
            ),
            child: k == '⌫' ? const Icon(Icons.backspace_rounded, color: yellow, size: 22) : Text(k, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
          ),
        ),
      );

  Widget game() {
    final a = kData[idx][0];
    final p = cw.pl.firstWhere((q) => q.i == idx);
    const rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM⌫'];
    final top = MediaQuery.of(context).padding.top, bot = MediaQuery.of(context).padding.bottom;
    return Column(children: [
      Container(
        padding: EdgeInsets.fromLTRB(14, top + 8, 14, 12),
        decoration: const BoxDecoration(color: red, borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)), border: Border(bottom: BorderSide(color: gold, width: 3)), boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)]),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            circ(Icons.arrow_back_ios_new_rounded, () => go(0)),
            Row(children: [pill('💎', '$gems'), const SizedBox(width: 10), pill('💡', '$hintsLeft')]),
            circ(Icons.menu_rounded, () => showDialog(context: context, builder: (_) => SimpleDialog(backgroundColor: violet, title: const Text('Menu'), children: [
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); start(); }, child: const Text('Restart game')),
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); showRules(); }, child: const Text('Rules')),
                  SimpleDialogOption(onPressed: () { Navigator.pop(context); go(0); }, child: const Text('Home')),
                ]))),
          ]),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [avatar(36, ring: 2), const SizedBox(width: 8), outlined('Who Asked That?', size: 24)]),
        ]),
      ),
      Expanded(
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 12, 10, 0),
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
                color: i == idx ? yellow : done.contains(i) ? green : violet, shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.6), width: 1.5),
              ),
              child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: i == idx ? ink : Colors.white)),
            ),
          ),
        ),
      ),
      Container(
        color: const Color(0xFF2A1F94), padding: const EdgeInsets.only(bottom: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [btn('💡 HINT · $hintsLeft left', hint, sec: true)]),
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
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(children: [
          Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF4B3AB8), Color(0xFF22135E)]))),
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

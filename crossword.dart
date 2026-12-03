import 'dart:math';

class Placed {
  final String w;
  final int i, r, c;
  final bool h;
  const Placed(this.w, this.i, this.r, this.c, this.h);
  List<String> get keys =>
      List.generate(w.length, (j) => '${r + (h ? 0 : j)},${c + (h ? j : 0)}');
}

class Cw {
  final Map<String, String> cells;
  final List<Placed> pl;
  Cw(this.cells, this.pl);
}

Cw? buildCw(List<String> ws, int seed) {
  final R = Random(seed);
  final order = List.generate(ws.length, (i) => i)
    ..sort((a, b) => ws[b].length - ws[a].length);
  final cells = <String, String>{};
  final dirs = <String, Set<bool>>{};
  final pl = <Placed>[];
  String k(int r, int c) => '$r,$c';

  bool can(String w, int r, int c, bool h) {
    final dr = h ? 0 : 1, dc = h ? 1 : 0;
    if (cells.containsKey(k(r - dr, c - dc)) ||
        cells.containsKey(k(r + dr * w.length, c + dc * w.length))) {
      return false;
    }
    var ov = 0;
    for (var j = 0; j < w.length; j++) {
      final rr = r + dr * j, cc = c + dc * j;
      final e = cells[k(rr, cc)];
      if (e != null) {
        if (e != w[j] || dirs[k(rr, cc)]!.contains(h)) return false;
        ov++;
      } else if (cells.containsKey(k(rr + dc, cc + dr)) ||
          cells.containsKey(k(rr - dc, cc - dr))) {
        return false;
      }
    }
    return ov > 0;
  }

  void put(int i, int r, int c, bool h) {
    final p = Placed(ws[i], i, r, c, h);
    for (final key in p.keys) {
      final j = p.keys.indexOf(key);
      cells[key] = ws[i][j];
      dirs.putIfAbsent(key, () => <bool>{}).add(h);
    }
    pl.add(p);
  }

  put(order[0], 0, 0, true);
  for (var n = 1; n < order.length; n++) {
    final i = order[n], w = ws[i];
    final cand = <List<dynamic>>[];
    for (final p in pl) {
      for (var a = 0; a < w.length; a++) {
        for (var b = 0; b < p.w.length; b++) {
          if (w[a] != p.w[b]) continue;
          final nh = !p.h;
          final pr = p.r + (p.h ? 0 : b), pc = p.c + (p.h ? b : 0);
          final r = nh ? pr : pr - a, c = nh ? pc - a : pc;
          if (can(w, r, c, nh)) cand.add([r, c, nh]);
        }
      }
    }
    if (cand.isEmpty) return null;
    final ch = cand[R.nextInt(cand.length)];
    put(i, ch[0] as int, ch[1] as int, ch[2] as bool);
  }
  return Cw(cells, pl);
}

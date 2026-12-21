import 'dart:math' as math;

/// Bağlama düzeni: alt tel La, orta tel Sol, üst tel Re.
class OpenString {
  const OpenString(this.name, this.note, this.cents, this.hz);
  final String name;
  final String note;

  /// Do'dan uzaklık, cent cinsinden (perde adlarını bulmak için).
  final int cents;
  final double hz;
}

const List<OpenString> openStrings = [
  OpenString('Alt', 'La', 900, 220.0),
  OpenString('Orta', 'Sol', 700, 196.0),
  OpenString('Üst', 'Re', 200, 146.83),
];

/// Bir oktavda 17 perde (Yalçın Tura oranları).
const List<double> _ratios = [
  1, 18 / 17, 12 / 11, 9 / 8, 81 / 68, 27 / 22, 81 / 64, 4 / 3, 24 / 17, //
  16 / 11, 3 / 2, 27 / 17, 18 / 11, 27 / 16, 16 / 9, 32 / 17, 64 / 33, 2,
];

/// 17. perdeden sonraki perdeler (ikinci oktav).
final List<double> _upper = [1, 2, 3, 4, 6, 7].map((i) => 2 * _ratios[i]).toList();

/// Sapta gösterilen en yüksek perde.
const int maxFret = 23;

/// Koma (ara) perdeleri.
const Set<int> microtonalFrets = {2, 5, 9, 12, 16, 19};

double fretRatio(int p) {
  if (p < 0 || p > maxFret) throw RangeError.range(p, 0, maxFret, 'perde');
  return p <= 17 ? _ratios[p] : _upper[p - 18];
}

/// Tel boyu [scale] iken perdenin eşikten uzaklığı.
double fretX(int p, {double scale = 1000}) => scale * (1 - 1 / fretRatio(p));

double frequencyOf(int string, int fret) => openStrings[string].hz * fretRatio(fret);

const List<List<String>> _names = [
  ['Do', ''], ['Do', 'yarım diyez'], ['Do', 'diyez'], ['Re', 'yarım bemol'], //
  ['Re', ''], ['Re', 'yarım diyez'], ['Mi', 'bemol'], ['Mi', 'yarım bemol'],
  ['Mi', ''], ['Fa', 'yarım bemol'], ['Fa', ''], ['Fa', 'yarım diyez'],
  ['Fa', 'diyez'], ['Sol', 'yarım bemol'], ['Sol', ''], ['Sol', 'yarım diyez'],
  ['Sol', 'diyez'], ['La', 'yarım bemol'], ['La', ''], ['La', 'yarım diyez'],
  ['Si', 'bemol'], ['Si', 'yarım bemol'], ['Si', ''], ['Do', 'yarım bemol'],
];

class NoteName {
  const NoteName(this.name, this.accidental, this.microtonal);
  final String name;
  final String accidental;
  final bool microtonal;

  String get full => accidental.isEmpty ? name : '$name $accidental';
}

/// Telin ve perdenin çeyrek ton hassasiyetinde nota adı.
NoteName noteNameOf(int string, int fret) {
  final c = openStrings[string].cents + 1200 * math.log(fretRatio(fret)) / math.ln2;
  final i = ((c / 50).round() % 24 + 24) % 24;
  return NoteName(_names[i][0], _names[i][1], i.isOdd);
}

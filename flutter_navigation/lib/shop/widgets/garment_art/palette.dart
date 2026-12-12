part of '../garment_art.dart';

// Палитра: базовые цвета и смешивание. Всё остальное получаем из цвета товара.
//   • `_lit`/`_dim` — светлее/темнее, `_ink`/`_glow` — полупрозрачные тень и блик;
//   • `_x` — зеркало по вертикальной оси сетки 100×100.

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);
const _silver = Color(0xFFC4C8CE);
const _brass = Color(0xFFC9A25A);
const _copper = Color(0xFFB87333);
const _steel = Color(0xFF5E636A); // тень хромированной пряжки
const _brassLight = Color(0xFFFFF4D6); // блик латуни

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color _lit(Color c, double t) => _mix(c, _white, t);
Color _dim(Color c, double t) => _mix(c, _black, t);
Color _ink(double a) => Color.fromRGBO(0, 0, 0, a);
Color _glow(double a) => Color.fromRGBO(255, 255, 255, a);

double _x(double x) => 100 - x; // зеркало по вертикальной оси

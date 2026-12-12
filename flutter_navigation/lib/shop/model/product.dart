import 'package:cupertino_ui/cupertino_ui.dart';

/// Вид вещи — по нему рисуется картинка (см. `GarmentArt`).
enum GarmentKind { tee, hoodie, dress, pants, coat, sneaker, bag, cap }

/// Ракурс картинки — для галереи в карточке товара.
enum GarmentView { front, back, detail }

/// Раздел каталога. `slug` — кусок адреса: `/catalog/dresses`.
enum Category {
  tops('tops', 'Футболки и худи', [GarmentKind.tee, GarmentKind.hoodie], 'Плотный хлопок, принты из лекции'),
  dresses('dresses', 'Платья', [GarmentKind.dress], 'От рубашки до миди — на каждый день'),
  pants('pants', 'Брюки', [GarmentKind.pants], 'Прямые джинсы, чёрный деним и чинос'),
  outerwear('outerwear', 'Верхняя одежда', [GarmentKind.coat], 'Пальто, тренч и пуховик на зиму 26'),
  shoes('shoes', 'Обувь', [GarmentKind.sneaker], 'Кеды и кроссовки на каждый день'),
  accessories('accessories', 'Аксессуары', [
    GarmentKind.bag,
    GarmentKind.cap,
  ], 'Сумки и кепки к любому образу');

  const Category(this.slug, this.title, this.kinds, this.blurb);

  final String slug;
  final String title;
  final List<GarmentKind> kinds;
  final String blurb;

  /// Параметр из адреса приходит строкой — и может быть мусором.
  static Category? fromSlug(String? slug) {
    for (final c in values) {
      if (c.slug == slug) return c;
    }
    return null;
  }
}

/// Сортировка — живёт в query-параметре: `?sort=price`.
enum Sort {
  popular('popular', 'Популярные'),
  price('price', 'Дешевле'),
  fresh('new', 'Новинки');

  const Sort(this.query, this.title);

  final String query;
  final String title;

  static Sort fromQuery(String? value) =>
      values.firstWhere((s) => s.query == value, orElse: () => Sort.popular);
}

/// Вариант цвета: имя для подписи, цвет для картинки. `trim` — отделка, если надо сменить.
@immutable
class ProductColor {
  const ProductColor(this.name, this.color, {this.trim});

  final String name;
  final Color color;
  final Color? trim;
}

/// Товар.
///   • `color` / `trim` — то, чем рисуется картинка; `colorName` — подпись этого цвета;
///   • `otherColors` — остальные варианты; `withColor` даёт копию, перекрашенную в выбранный;
///   • `oldPrice` — цена до скидки, `null` — скидки нет; `soldOut` — размеры, которых нет.
@immutable
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.kind,
    required this.price,
    required this.color,
    required this.trim,
    this.colorName = '',
    this.otherColors = const [],
    this.isNew = false,
    this.popularity = 0,
    this.sizes = const ['XS', 'S', 'M', 'L', 'XL'],
    this.soldOut = const [],
    this.oldPrice,
    this.rating = 0,
    this.reviewsCount = 0,
    this.sku = '',
    this.description = '',
    this.details = const [],
    this.composition = '',
    this.care = const [],
    this.fit = '',
  });

  final String id;
  final String title;
  final GarmentKind kind;
  final int price;
  final Color color;
  final Color trim;
  final String colorName;
  final List<ProductColor> otherColors;
  final bool isNew;
  final int popularity;
  final List<String> sizes;
  final List<String> soldOut;
  final int? oldPrice;
  final double rating;
  final int reviewsCount;
  final String sku;
  final String description;

  /// «Детали»: застёжка, карманы, длина — короткими пунктами.
  final List<String> details;
  final String composition;
  final List<String> care;
  final String fit;

  Category get category => Category.values.firstWhere((c) => c.kinds.contains(kind));

  /// Все варианты цвета; первый — тот, в котором товар пришёл.
  List<ProductColor> get colors => [ProductColor(colorName, color, trim: trim), ...otherColors];

  /// Копия в другом цвете — для картинки; остальное не меняется.
  Product withColor(ProductColor c) => Product(
    id: id,
    title: title,
    kind: kind,
    price: price,
    color: c.color,
    trim: c.trim ?? trim,
    colorName: c.name,
    otherColors: otherColors,
    isNew: isNew,
    popularity: popularity,
    sizes: sizes,
    soldOut: soldOut,
    oldPrice: oldPrice,
    rating: rating,
    reviewsCount: reviewsCount,
    sku: sku,
    description: description,
    details: details,
    composition: composition,
    care: care,
    fit: fit,
  );

  /// Скидка в процентах, `null` — без скидки.
  int? get discount {
    final old = oldPrice;
    if (old == null || old <= price) return null;
    return ((old - price) * 100 / old).round();
  }

  String get priceText => formatRubles(price);

  /// «Выгода 2 400 ₽» — разница со старой ценой.
  String? get savingText => oldPrice == null ? null : 'Выгода ${formatRubles(oldPrice! - price)}';

  String? get oldPriceText => oldPrice == null ? null : formatRubles(oldPrice!);

  String get reviewsText => '$reviewsCount ${pluralRu(reviewsCount, 'отзыв', 'отзыва', 'отзывов')}';

  String get ratingText => rating.toStringAsFixed(1).replaceAll('.', ',');
}

/// Неразрывный пробел: «18 990 ₽» не разорвётся на две строки.
const _nbsp = '\u00A0';

/// 18990 → «18 990 ₽»: разряды через неразрывный пробел.
String formatRubles(int value) {
  final digits = value.toString();
  final result = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final isGroupStart = i > 0 && (digits.length - i) % 3 == 0;
    if (isGroupStart) result.write(_nbsp);
    result.write(digits[i]);
  }
  return '$result$_nbsp₽';
}

/// Русское множественное: pluralRu(1, 'отзыв', 'отзыва', 'отзывов') → «отзыв»; 2 → «отзыва»; 5 → «отзывов».
String pluralRu(int count, String one, String few, String many) {
  final lastDigit = count % 10;
  final lastTwoDigits = count % 100;
  final isTeen = lastTwoDigits >= 11 && lastTwoDigits <= 14;
  if (lastDigit == 1 && !isTeen) return one;
  if (lastDigit >= 2 && lastDigit <= 4 && !isTeen) return few;
  return many;
}

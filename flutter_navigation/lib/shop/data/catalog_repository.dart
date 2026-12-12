// Источник данных «как будто сеть»:
//   • Future — один ответ когда-нибудь потом (список товаров, карточка);
//   • Stream — много значений во времени (отсчёт до конца скидки, «сейчас смотрят»);
//   • ответы кешируются: первый заход — скелетон и задержка, повторный — мгновенно.
import 'dart:async';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../model/product.dart';

/// Каталог «как будто из сети»: Future для списков и карточки, Stream для отсчёта и «смотрят».
class CatalogRepository {
  CatalogRepository({this.latency = const Duration(milliseconds: 300)});

  /// Задержка «сети»: для демонстрации медленной сети передайте побольше.
  final Duration latency;

  // Кеш по запросу: ключ — запись (метод, параметры), значение — уже запущенный Future.
  final _cache = <Object, Future<Object?>>{};

  /// Сбросить кеш — потянули вниз, чтобы обновить.
  void clearCache() => _cache.clear();

  Future<T> _remember<T>(Object key, T Function() compute) {
    final hit = _cache[key];
    if (hit != null) return hit.then((value) => value as T);
    final future = Future<void>.delayed(latency).then((_) => compute());
    _cache[key] = future;
    // Ошибку не кешируем: «Повторить» должен сходить в «сеть» снова.
    future.then(
      (_) {},
      onError: (Object _) {
        _cache.remove(key);
      },
    );
    return future;
  }

  // Future ──
  Future<List<Product>> products({Category? category, Sort sort = Sort.popular}) {
    return _remember(('products', category, sort), () {
      final list = [
        for (final p in _products)
          if (category == null || p.category == category) p,
      ];
      switch (sort) {
        case Sort.popular:
          list.sort((a, b) => b.popularity.compareTo(a.popularity));
        case Sort.price:
          list.sort((a, b) => a.price.compareTo(b.price));
        case Sort.fresh:
          list.sort((a, b) => (b.isNew ? 1 : 0).compareTo(a.isNew ? 1 : 0));
      }
      return list;
    });
  }

  Future<List<Product>> fresh() {
    return _remember('fresh', () {
      return [
        for (final p in _products)
          if (p.isNew) p,
      ];
    });
  }

  /// Товара может не быть: адрес `/product/999` набрали руками.
  Future<Product> byId(String id) {
    return _remember(('byId', id), () {
      return _products.firstWhere((p) => p.id == id, orElse: () => throw ProductNotFound(id));
    });
  }

  /// «Похожие»: сначала тот же раздел, потом остальные — ближе по цене. Сам товар не предлагаем.
  Future<List<Product>> similar(Product product, {int limit = 6}) {
    return _remember(('similar', product.id, limit), () {
      int distance(Product p) {
        final otherCategory = p.category == product.category ? 0 : 100000;
        return otherCategory + (p.price - product.price).abs();
      }

      final list = [
        for (final p in _products)
          if (p.id != product.id) p,
      ];
      list.sort((a, b) => distance(a).compareTo(distance(b)));
      return list.take(limit).toList();
    });
  }

  /// «С этим носят»: самые популярные вещи из разделов, которые дополняют образ.
  Future<List<Product>> completeLook(Product product, {int limit = 6}) {
    return _remember(('completeLook', product.id, limit), () {
      final categories = _goesWith[product.category]!;
      final list = [
        for (final p in _products)
          if (categories.contains(p.category)) p,
      ];
      list.sort((a, b) => b.popularity.compareTo(a.popularity));
      return list.take(limit).toList();
    });
  }

  /// Всё со скидкой — сначала самые большие скидки.
  Future<List<Product>> onSale() {
    return _remember('onSale', () {
      final list = [
        for (final p in _products)
          if (p.discount != null) p,
      ];
      list.sort((a, b) => b.discount!.compareTo(a.discount!));
      return list;
    });
  }

  /// Синхронно — для избранного, где данные уже есть в памяти.
  Product? cached(String id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  // Stream ──
  /// Тик раз в секунду до конца скидки. Подписались — пошли значения, отписались — тишина.
  Stream<Duration> saleCountdown(DateTime endsAt) async* {
    while (true) {
      final left = endsAt.difference(DateTime.now());
      yield left.isNegative ? Duration.zero : left;
      if (left.isNegative) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  /// «Сейчас смотрят» — шумное число, приходит когда захочет.
  Stream<int> watchers(String productId) {
    final random = Random(productId.hashCode);
    var value = 3 + random.nextInt(20);
    return Stream.periodic(const Duration(milliseconds: 1600), (_) {
      value = max(1, value + random.nextInt(5) - 2);
      return value;
    });
  }
}

/// Что с чем носят: раздел → разделы, которые дополняют образ.
const _goesWith = {
  Category.tops: [Category.pants, Category.shoes, Category.accessories],
  Category.dresses: [Category.outerwear, Category.shoes, Category.accessories],
  Category.pants: [Category.tops, Category.shoes],
  Category.outerwear: [Category.tops, Category.pants, Category.accessories],
  Category.shoes: [Category.pants, Category.tops],
  Category.accessories: [Category.tops, Category.outerwear],
};

/// Товара с таким id нет — экран покажет ошибку.
class ProductNotFound implements Exception {
  ProductNotFound(this.id);

  final String id;

  @override
  String toString() => 'Товар $id не найден';
}

const _graphite = Color(0xFF3B3B3B);
const _milk = Color(0xFFEDE6DA);
const _sky = Color(0xFF31B9F6);
const _ink = Color(0xFF1D3557);
const _sand = Color(0xFFC9A66B);
const _olive = Color(0xFF6B7F3A);
const _berry = Color(0xFFB23A66);
const _rust = Color(0xFFB5562B);
const _snow = Color(0xFFF5F5F5);
const _black = Color(0xFF151515);

// Готовые варианты цвета — товары ссылаются на них в otherColors.
const _cMilk = ProductColor('Молочный', _milk, trim: _graphite);
const _cGraphite = ProductColor('Графит', _graphite, trim: _milk);
const _cSky = ProductColor('Голубой', _sky, trim: _ink);
const _cInk = ProductColor('Тёмно-синий', _ink, trim: _sand);
const _cSand = ProductColor('Песочный', _sand, trim: _graphite);
const _cOlive = ProductColor('Оливковый', _olive, trim: _milk);
const _cBerry = ProductColor('Ягодный', _berry, trim: _milk);
const _cSnow = ProductColor('Белый', _snow, trim: _graphite);
const _cBlack = ProductColor('Чёрный', _black, trim: _milk);

const _cottonCare = [
  'Стирка при 30 °C, наизнанку',
  'Не отбеливать',
  'Гладить при 110 °C',
  'Сушить в расправленном виде',
];
const _delicateCare = [
  'Деликатная стирка при 30 °C',
  'Не отжимать в машине',
  'Гладить через ткань',
  'Сушить на плечиках',
];
const _coatCare = ['Только сухая чистка', 'Не стирать', 'Хранить в чехле на плечиках'];
const _shoeCare = ['Протирать влажной губкой', 'Не стирать в машине', 'Сушить вдали от батареи'];
const _shoeSizes = ['38', '39', '40', '41', '42', '43', '44'];
const _one = ['один'];

const _products = <Product>[
  Product(
    id: '1',
    title: 'Футболка «Виджет»',
    kind: GarmentKind.tee,
    price: 1990,
    oldPrice: 2490,
    color: _milk,
    trim: _sky,
    colorName: 'Молочный',
    otherColors: [_cGraphite, _cSky],
    isNew: true,
    popularity: 90,
    rating: 4.8,
    reviewsCount: 214,
    sku: 'MS-TEE-001',
    soldOut: ['XS'],
    description: 'Базовая футболка из плотного хлопка 220 г/м² с маленьким принтом «Widget» на груди. Ткань мягкая, но не тонкая: не просвечивает, не скручивается по швам и держит форму после десятков стирок. Носите отдельно летом или под расстёгнутую рубашку и свитшот в межсезонье. Лучше всего — с прямыми джинсами и белыми кедами.',
    details: [
      'Круглый вырез с рибаной 2 см',
      'Принт — шелкография, не трескается',
      'Боковые швы, без скручивания',
      'Длина по спинке 70 см (M)',
    ],
    composition: '100% хлопок, плотность 220 г/м²',
    care: _cottonCare,
    fit: 'Рост модели 178 см, размер M. Прямой крой.',
  ),
  Product(
    id: '2',
    title: 'Футболка оверсайз',
    kind: GarmentKind.tee,
    price: 2490,
    oldPrice: 3110,
    color: _graphite,
    trim: _milk,
    colorName: 'Графит',
    otherColors: [_cMilk, _cOlive],
    popularity: 70,
    rating: 4.6,
    reviewsCount: 97,
    sku: 'MS-TEE-002',
    description: 'Свободная футболка со спущенным плечом и удлинённой спинкой. Хлопок с каплей эластана мягко тянется и быстро возвращает форму, ткань приятная и плотная на ощупь. Носите навыпуск с чинос или прямыми джинсами, а осенью — под оверсайз-пиджак. Подходит на весь год как базовый слой.',
    details: [
      'Спущенная линия плеча',
      'Удлинённая спинка +3 см',
      'Широкая горловина-рибана',
      'Длина по спинке 74 см (L)',
    ],
    composition: '95% хлопок, 5% эластан',
    care: _cottonCare,
    fit: 'Рост модели 182 см, размер L. Оверсайз — можно брать на размер меньше.',
  ),
  Product(
    id: '3',
    title: 'Худи «Hot Reload»',
    kind: GarmentKind.hoodie,
    price: 5990,
    oldPrice: 7490,
    color: Color(0xFFC49A86),
    trim: _ink,
    colorName: 'Пыльная роза',
    otherColors: [_cGraphite, _cMilk, _cBlack],
    isNew: true,
    popularity: 99,
    rating: 4.9,
    reviewsCount: 386,
    sku: 'MS-HOO-003',
    soldOut: ['XL'],
    description: 'Тёплое худи цвета пыльной розы из футера с начёсом и вышивкой «Hot Reload» на спине. Внутри — мягкий пушистый ворс, снаружи — гладкая плотная петля, которая не скатывается. Капюшон на двойной подкладке держит форму, а карман-кенгуру вмещает телефон и ключи. Приглушённый розовый спокойно сочетается с графитом, денимом и молочным: носите с чёрными джинсами и кроссовками или под пальто «Декларатив» зимой.',
    details: [
      'Капюшон на двойной подкладке, плоские шнурки',
      'Карман-кенгуру',
      'Вышивка на спине',
      'Манжеты и низ из рибаны',
      'Длина по спинке 72 см (M)',
    ],
    composition: '80% хлопок, 20% полиэстер; футер с начёсом',
    care: _cottonCare,
    fit: 'Рост модели 178 см, размер M. Свободная посадка.',
  ),
  Product(
    id: '4',
    title: 'Свитшот оверсайз',
    kind: GarmentKind.hoodie,
    price: 6490,
    oldPrice: 8110,
    color: Color(0xFF8FA58A),
    trim: _milk,
    colorName: 'Шалфей',
    otherColors: [_cGraphite, _cSand],
    popularity: 55,
    rating: 4.5,
    reviewsCount: 63,
    sku: 'MS-HOO-004',
    description: 'Свитшот оверсайз цвета шалфея — без капюшона и без молнии, просто мягкий базовый верх. Плотный трикотаж гладкий снаружи и бархатистый внутри, без начёса: комфортно и весной, и в тёплом офисе. Спущенное плечо и широкая рибана на манжетах и по низу дают расслабленный силуэт. Носите поверх футболки с прямыми джинсами и кедами или с чинос.',
    details: [
      'Круглый вырез с рибаной',
      'Спущенная линия плеча',
      'Широкие манжеты и низ из рибаны',
      'Без капюшона и молнии',
      'Длина по спинке 71 см (L)',
    ],
    composition: '80% хлопок, 20% полиэстер; трикотаж без начёса',
    care: _cottonCare,
    fit: 'Рост модели 185 см, размер L. Оверсайз — можно брать на размер меньше.',
  ),
  Product(
    id: '5',
    title: 'Платье с запахом',
    kind: GarmentKind.dress,
    price: 7490,
    oldPrice: 9360,
    color: _berry,
    trim: _milk,
    colorName: 'Ягодный',
    otherColors: [_cInk, _cMilk],
    popularity: 80,
    rating: 4.7,
    reviewsCount: 152,
    sku: 'MS-DRS-005',
    soldOut: ['XS', 'XL'],
    description: 'Платье с запахом ягодного цвета из струящейся вискозы. Запах и длинный пояс-завязка подчёркивают талию и подстраиваются под фигуру, V-образный вырез вытягивает силуэт. Ткань лёгкая и прохладная, приятно холодит в жару и почти не мнётся за день. С кедами — на каждый день, с босоножками и тонким ремешком часов — на вечер.',
    details: [
      'Запах с поясом-завязкой',
      'V-образный вырез',
      'Рукав до локтя',
      'Юбка-миди с мягкими складками',
      'Длина изделия 118 см',
    ],
    composition: '100% вискоза',
    care: _delicateCare,
    fit: 'Рост модели 172 см, размер S. Запах регулирует посадку по талии.',
  ),
  Product(
    id: '6',
    title: 'Платье-комбинация',
    kind: GarmentKind.dress,
    price: 8990,
    oldPrice: 11240,
    color: Color(0xFFF0C2B0),
    trim: _sky,
    colorName: 'Персиковый',
    otherColors: [_cBlack, _cBerry],
    isNew: true,
    popularity: 60,
    rating: 4.8,
    reviewsCount: 41,
    sku: 'MS-DRS-006',
    description: 'Платье-комбинация персикового цвета с мелким цветочным принтом, на тонких регулируемых бретелях. Матовый сатин струится и красиво двигается при ходьбе, а крой по косой мягко ложится по фигуре. Летом — с босоножками, в межсезонье — поверх тонкой водолазки или под тренч и ботинки.',
    details: [
      'Тонкие регулируемые бретели',
      'Цветочный принт',
      'Крой по косой',
      'Подкладка из вискозы',
      'Длина изделия 112 см',
    ],
    composition: '92% полиэстер, 8% эластан; подкладка — 100% вискоза',
    care: _delicateCare,
    fit: 'Рост модели 174 см, размер S. Длина изделия 112 см.',
  ),
  Product(
    id: '7',
    title: 'Платье льняное',
    kind: GarmentKind.dress,
    price: 4990,
    oldPrice: 6240,
    color: Color(0xFFE4DCD3),
    trim: _rust,
    colorName: 'Овсяный',
    otherColors: [_cSnow, _cSky],
    popularity: 40,
    rating: 4.4,
    reviewsCount: 58,
    sku: 'MS-DRS-007',
    description: 'Льняное платье овсяного цвета свободного кроя — спокойная база для лета. Лён с хлопком дышит и не липнет в жару, а хлопок делает ткань мягче и меньше мнётся. Натуральная фактура и тёплый неокрашенный оттенок хорошо смотрятся с загаром. Носите на море с сандалиями или в городе с кедами и сумкой-шопером.',
    details: [
      'Свободный прямой силуэт',
      'Короткий рукав',
      'Круглый вырез',
      'Боковые карманы в швах',
      'Длина изделия 104 см',
    ],
    composition: '55% лён, 45% хлопок',
    care: _delicateCare,
    fit: 'Рост модели 170 см, размер XS. Свободный силуэт.',
  ),
  Product(
    id: '8',
    title: 'Джинсы чёрные',
    kind: GarmentKind.pants,
    price: 5490,
    color: Color(0xFF1E1E20),
    trim: _graphite,
    colorName: 'Чёрный',
    otherColors: [_cSand, _cBlack],
    popularity: 85,
    rating: 4.7,
    reviewsCount: 233,
    sku: 'MS-PNT-008',
    description: 'Чёрные джинсы из плотного денима с каплей эластана: держат цвет и форму, удобно садятся с первого дня. Классические пять карманов, без лишних деталей — подходят и к кроссовкам, и к ботинкам. Глубокий чёрный не выгорает после стирок наизнанку. Сочетайте с худи «Hot Reload», свитшотом или оверсайз-футболкой.',
    details: [
      'Пять карманов',
      'Застёжка на молнию и пуговицу',
      'Чёрная фурнитура',
      'Прямой крой, средняя посадка',
      'Длина по внутреннему шву 80 см (M)',
    ],
    composition: '98% хлопок, 2% эластан; деним 12 oz',
    care: ['Стирка при 30 °C, наизнанку', 'Стирать с тёмными вещами', 'Не сушить в машине'],
    fit: 'Рост модели 180 см, размер M. Прямой крой, средняя талия.',
  ),
  Product(
    id: '9',
    title: 'Джинсы прямые',
    kind: GarmentKind.pants,
    price: 4990,
    oldPrice: 5870,
    color: _ink,
    trim: _sand,
    colorName: 'Индиго',
    otherColors: [_cGraphite, _cSnow],
    popularity: 95,
    rating: 4.6,
    reviewsCount: 418,
    sku: 'MS-PNT-009',
    soldOut: ['XS'],
    description: 'Джинсы прямого кроя из плотного денима 13 oz без растяжения. Поначалу деним жёсткий, но через пару недель садится по фигуре и красиво вытирается на сгибах. Это база на любой сезон: с футболкой летом, со свитером и пальто зимой. Подворачивайте низ, чтобы показать кеды.',
    details: [
      'Застёжка на болты',
      'Пять карманов',
      'Медная фурнитура',
      'Прямой крой, средняя посадка',
      'Длина по внутреннему шву 81 см (32/32)',
    ],
    composition: '100% хлопок, деним 13 oz',
    care: ['Стирка при 30 °C, наизнанку', 'Стирать отдельно первые разы', 'Не сушить в машине'],
    fit: 'Рост модели 183 см, размер M (32/32). Прямой крой, средняя талия.',
  ),
  Product(
    id: '10',
    title: 'Брюки чинос',
    kind: GarmentKind.pants,
    price: 6290,
    color: Color(0xFFCDB9A5),
    trim: _graphite,
    colorName: 'Каменный',
    otherColors: [_cGraphite, _cSand],
    isNew: true,
    popularity: 30,
    rating: 4.5,
    reviewsCount: 27,
    sku: 'MS-PNT-010',
    description: 'Брюки чинос цвета камня из хлопкового твила — спокойная альтернатива джинсам. Ткань плотная, но мягкая, немного эластана добавляет свободы в движении. Прямые штанины слегка сужаются к низу — можно подвернуть над кедами. Носите с заправленной футболкой и кедами или со свитшотом и лоферами.',
    details: [
      'Застёжка на молнию и пуговицу',
      'Косые боковые карманы',
      'Два прорезных кармана сзади',
      'Слегка зауженный низ',
      'Длина по внутреннему шву 80 см (M)',
    ],
    composition: '97% хлопок, 3% эластан; твил',
    care: _cottonCare,
    fit: 'Рост модели 178 см, размер M. Средняя посадка, прямой крой.',
  ),
  Product(
    id: '11',
    title: 'Пальто «Декларатив»',
    kind: GarmentKind.coat,
    price: 18990,
    oldPrice: 23740,
    color: Color(0xFFD2BCA6),
    trim: _graphite,
    colorName: 'Кэмел светлый',
    otherColors: [_cGraphite, _cMilk],
    isNew: true,
    popularity: 75,
    rating: 4.9,
    reviewsCount: 74,
    sku: 'MS-OUT-011',
    soldOut: ['XS'],
    description: 'Пальто прямого кроя из шерсти с кашемиром — главная вещь зимней капсулы. Ткань плотная и тёплая, при этом мягкая и не колется даже на шее. Свободный крой спокойно садится поверх худи или свитшота. Носите с широкими брюками и кедами — или с платьем миди и ботинками.',
    details: [
      'Скрытая застёжка на пуговицах',
      'Глубокие прорезные карманы',
      'Подкладка из купры',
      'Шлица на спинке',
      'Длина ниже колена — 112 см (M)',
    ],
    composition: '70% шерсть, 20% полиамид, 10% кашемир',
    care: _coatCare,
    fit: 'Рост модели 178 см, размер M. Длина ниже колена, свободно садится на худи.',
  ),
  Product(
    id: '12',
    title: 'Тренч',
    kind: GarmentKind.coat,
    price: 15490,
    oldPrice: 19360,
    color: Color(0xFFB8916A),
    trim: _rust,
    colorName: 'Кэмел',
    otherColors: [_cSand, _cInk],
    popularity: 50,
    rating: 4.6,
    reviewsCount: 88,
    sku: 'MS-OUT-012',
    description: 'Классический двубортный тренч из хлопкового габардина с поясом и погонами. Ткань с водоотталкивающей пропиткой не боится мороси и держит форму весь день. Носите с поясом, завязанным сзади, или нараспашку поверх платья. Весна и ранняя осень — его сезон.',
    details: [
      'Двубортная застёжка',
      'Пояс и манжеты с хлястиками',
      'Погоны и штормовая планка',
      'Карманы с клапанами',
      'Длина миди — 108 см',
    ],
    composition: '100% хлопок, габардин; подкладка — 100% полиэстер',
    care: _coatCare,
    fit: 'Рост модели 176 см, размер S. Длина миди.',
  ),
  Product(
    id: '13',
    title: 'Пуховик',
    kind: GarmentKind.coat,
    price: 21990,
    oldPrice: 27490,
    color: _black,
    trim: _sky,
    colorName: 'Чёрный',
    otherColors: [_cOlive, _cMilk],
    popularity: 88,
    rating: 4.8,
    reviewsCount: 301,
    sku: 'MS-OUT-013',
    description: 'Тёплый пуховик до −25 °C с высоким воротом и съёмным капюшоном. Натуральный пух держит тепло, а верх из плотного полиамида не продувается, не промокает и не шуршит при движении. Внутренний карман для телефона и манжеты-напульсники защищают от ветра. Под ним хватает места для свитера.',
    details: [
      'Съёмный капюшон на кнопках',
      'Двусторонняя молния и ветрозащитная планка',
      'Внутренние манжеты-напульсники',
      'Внутренний карман на молнии',
      'Длина до середины бедра — 82 см',
    ],
    composition: 'Верх — 100% полиамид; утеплитель — 90% пух, 10% перо',
    care: ['Деликатная стирка при 30 °C', 'Сушить с теннисными мячиками', 'Не гладить'],
    fit: 'Рост модели 184 см, размер L. Посадка с запасом под свитер.',
  ),
  Product(
    id: '14',
    title: 'Кеды кремовые',
    kind: GarmentKind.sneaker,
    price: 6990,
    color: Color(0xFFEFEBE3),
    trim: _sky,
    colorName: 'Кремовый',
    otherColors: [_cBlack, _cMilk],
    popularity: 92,
    rating: 4.7,
    reviewsCount: 529,
    sku: 'MS-SHO-014',
    sizes: _shoeSizes,
    soldOut: ['38', '44'],
    description: 'Минималистичные кеды из гладкой кожи на вулканизированной подошве. Кожа мягкая с первого дня, а латексная стелька пружинит и не натирает. Голубой задник — единственная деталь, которая выдаёт MyShop. Подходят ко всему: от джинсов до платья миди.',
    details: [
      'Верх из цельного куска кожи',
      'Вулканизированная подошва',
      'Съёмная латексная стелька',
      'Вощёные шнурки',
    ],
    composition: 'Верх — натуральная кожа; подошва — резина; стелька — латекс',
    care: _shoeCare,
    fit: 'Размер в размер. Полнота стандартная.',
  ),
  Product(
    id: '15',
    title: 'Кроссовки беговые',
    kind: GarmentKind.sneaker,
    price: 9490,
    color: Color(0xFF4F5B70),
    trim: _snow,
    colorName: 'Сине-серый',
    otherColors: [_cGraphite, _cSnow],
    isNew: true,
    popularity: 65,
    rating: 4.6,
    reviewsCount: 112,
    sku: 'MS-SHO-015',
    sizes: _shoeSizes,
    description: 'Лёгкие беговые кроссовки с пеной средней жёсткости. Сетчатый верх дышит и сохнет за пару часов, а светоотражающие вставки на пятке видны в темноте. Подходят для пробежек до 10 км и для города. Носите с чёрными джинсами и худи или со спортивным костюмом.',
    details: [
      'Сетчатый верх',
      'Пена EVA в промежуточной подошве',
      'Светоотражающие вставки',
      'Петля на пятке',
      'Вес 260 г (размер 42)',
    ],
    composition: 'Верх — текстиль; подошва — пена EVA и резина',
    care: _shoeCare,
    fit: 'Маломерят на полразмера — берите на размер больше.',
  ),
  Product(
    id: '16',
    title: 'Сумка-шопер',
    kind: GarmentKind.bag,
    price: 2990,
    oldPrice: 4270,
    color: _milk,
    trim: _ink,
    colorName: 'Молочный',
    otherColors: [_cGraphite, _cOlive],
    popularity: 58,
    rating: 4.7,
    reviewsCount: 146,
    sku: 'MS-ACC-016',
    sizes: _one,
    description: 'Вместительный шопер из плотного канваса 380 г/м². Ткань держит форму даже пустой, а с годами только приятнее на ощупь. Внутри — карман на молнии для ключей и карт; влезает ноутбук 16″ и обед. Носите на плече с любым образом — от джинсов до пальто.',
    details: [
      'Внутренний карман на молнии',
      'Дно с укреплённой вставкой',
      'Ручки 60 см — носится на плече',
      'Размер 38 × 42 × 12 см',
    ],
    composition: '100% хлопок, канвас 380 г/м²',
    care: ['Ручная стирка при 30 °C', 'Не отбеливать', 'Сушить в расправленном виде'],
    fit: 'Размер 38 × 42 × 12 см, ручки 60 см.',
  ),
  Product(
    id: '17',
    title: 'Сумка через плечо',
    kind: GarmentKind.bag,
    price: 4490,
    color: Color(0xFF7A4E3A),
    trim: _sand,
    colorName: 'Коричневый',
    otherColors: [_cBlack, _cSand],
    isNew: true,
    popularity: 45,
    rating: 4.5,
    reviewsCount: 36,
    sku: 'MS-ACC-017',
    sizes: _one,
    description: 'Компактная сумка через плечо из мягкой экокожи с регулируемым ремнём. Два отделения: в переднем — телефон, в основном — всё остальное. Ремень регулируется от 70 до 130 см — носите на плече или через грудь. Тёплый терракотовый цвет оживляет и базовый, и вечерний образ.',
    details: [
      'Два отделения на молнии',
      'Регулируемый ремень 70–130 см',
      'Металлическая фурнитура',
      'Размер 24 × 16 × 7 см',
    ],
    composition: 'Верх — экокожа; подкладка — 100% полиэстер',
    care: ['Протирать влажной салфеткой', 'Хранить набитой бумагой'],
    fit: 'Размер 24 × 16 × 7 см, ремень 70–130 см.',
  ),
  Product(
    id: '18',
    title: 'Кепка «Stateless»',
    kind: GarmentKind.cap,
    price: 1790,
    color: _graphite,
    trim: _sky,
    colorName: 'Графит',
    otherColors: [_cSky, _cMilk],
    popularity: 66,
    rating: 4.4,
    reviewsCount: 79,
    sku: 'MS-ACC-018',
    sizes: _one,
    description: 'Шестиклинка из хлопкового твила с вышивкой «Stateless» и изогнутым козырьком. Ткань плотная, но дышит, а козырёк не ломается и держит форму. Ремешок сзади подгоняет кепку на любой обхват. Носите с худи и чинос или с футболкой и джинсами.',
    details: [
      'Шесть клиньев, вентиляционные люверсы',
      'Изогнутый козырёк',
      'Вышивка спереди',
      'Регулируемый ремешок с пряжкой',
    ],
    composition: '100% хлопок, твил',
    care: ['Только ручная стирка', 'Не сушить на батарее'],
    fit: 'Обхват головы 54–60 см.',
  ),
];

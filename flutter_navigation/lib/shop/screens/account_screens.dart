// Избранное, профиль, заказы, вход, 404.
//   • избранное подписано на FavoritesScope: убрали сердечко — экран перестроился;
//   • профиль — сгруппированные списки Купертино; заказы закрыты guard'ом;
//   • вход возвращает туда, откуда отправили (`from` из адреса).
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';

import '../../core/theme.dart';
import '../../core/theme_setting.dart';
import '../../core/ui.dart';
import '../model/product.dart';
import '../app_scope.dart';
import '../navigation.dart';
import '../state/favorites_scope.dart';
import '../../navigation/navigation_switcher_section.dart';
import '../state/rebuild_highlighter.dart';
import '../state/session.dart';
import '../widgets/common.dart';

/// Избранное: подписано на FavoritesScope — убрали сердечко, экран перестроился.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Подписка на избранное: убрали сердечко — экран перестроился.
    final ids = FavoritesScope.of(context).ids;
    final repository = AppScope.repositoryOf(context);
    final products = [for (final id in ids) ?repository.cached(id)];
    if (products.isEmpty) {
      return ShopPage(
        title: 'Избранное',
        children: [
          EmptyState(
            icon: CupertinoIcons.heart,
            title: 'Здесь пока пусто',
            subtitle: 'Нажмите ♥ на понравившейся вещи — она появится здесь.',
            action: 'Перейти в каталог',
            onAction: () => context.navigation.openTab(AppTab.catalog),
          ),
        ],
      );
    }
    final total = products.fold(0, (sum, p) => sum + p.price);
    return ShopPage(
      title: 'Избранное',
      slivers: [ContentWidth(sliver: ProductSliverGrid(products: products))],
      children: [
        RebuildHighlighter(
          label: 'favorites',
          child: Padding(
            padding: const EdgeInsets.only(top: Space.s, bottom: Space.l),
            child: Text(
              '${products.length} ${pluralRu(products.length, 'вещь', 'вещи', 'вещей')} · ${formatRubles(total)}',
              style: context.text.muted,
            ),
          ),
        ),
      ],
    );
  }
}

/// Профиль: аккаунт, покупки и переключатели для лекции.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return ShopPage(
      title: 'Профиль',
      children: [
        ProfileHeader(name: session.name),
        const SizedBox(height: Space.l),
        const _AppearanceGroup(),
        _PurchasesGroup(isSignedIn: session.isSignedIn),
        _AccountGroup(session: session),
        const _LectureGroup(),
        // Есть только в общем запуске (lib/main.dart); в main_*.dart блока нет.
        const NavigationSwitcherSection(),
      ],
    );
  }
}

/// «Внешний вид»: тема — системная, светлая или тёмная.
class _AppearanceGroup extends StatelessWidget {
  const _AppearanceGroup();

  @override
  Widget build(BuildContext context) {
    final selected = ThemeSetting.of(context);
    return SettingsGroup(
      title: 'Внешний вид',
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Тема', style: context.text.body),
              const SizedBox(height: Space.s),
              CupertinoSlidingSegmentedControl<AppThemeMode>(
                groupValue: selected,
                children: {
                  for (final mode in AppThemeMode.values) mode: Text(mode.title),
                },
                onValueChanged: (mode) {
                  if (mode != null) ThemeSetting.notifierOf(context).value = mode;
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Покупки»: заказы, избранное, адрес.
class _PurchasesGroup extends StatelessWidget {
  const _PurchasesGroup({required this.isSignedIn});

  final bool isSignedIn;

  @override
  Widget build(BuildContext context) {
    final favoritesCount = FavoritesScope.of(context).ids.length;
    return SettingsGroup(
      title: 'Покупки',
      children: [
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.bag),
          title: const Text('Мои заказы'),
          additionalInfo: Text(isSignedIn ? '3' : 'после входа'),
          trailing: const CupertinoListTileChevron(),
          onTap: context.navigation.openOrders,
        ),
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.heart),
          title: const Text('Избранное'),
          additionalInfo: Text('$favoritesCount'),
          trailing: const CupertinoListTileChevron(),
          onTap: () => context.navigation.openTab(AppTab.favorites),
        ),
        const CupertinoListTile(
          leading: SettingsIcon(CupertinoIcons.location),
          title: Text('Адрес доставки'),
          additionalInfo: Text('Москва'),
        ),
      ],
    );
  }
}

/// «Аккаунт»: войти или выйти.
class _AccountGroup extends StatelessWidget {
  const _AccountGroup({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final Widget tile;
    if (session.isSignedIn) {
      tile = CupertinoListTile(
        leading: const SettingsIcon(CupertinoIcons.square_arrow_right),
        title: Text('Выйти', style: TextStyle(color: context.palette.danger)),
        onTap: session.signOut,
      );
    } else {
      tile = CupertinoListTile(
        leading: const SettingsIcon(CupertinoIcons.person_crop_circle),
        title: const Text('Войти'),
        additionalInfo: const Text('/login'),
        trailing: const CupertinoListTileChevron(),
        onTap: () => context.navigation.openLogin(),
      );
    }
    return SettingsGroup(title: 'Аккаунт', children: [tile]);
  }
}

/// «Для лекции»: подсветка перестроек, бейдж «где мы», текущая навигация, платформа.
class _LectureGroup extends StatelessWidget {
  const _LectureGroup();

  @override
  Widget build(BuildContext context) {
    final dependencies = AppScope.dependenciesOf(context);
    return SettingsGroup(
      title: 'Для лекции',
      children: [
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.sparkles),
          title: const Text('Подсветка перестроек'),
          trailing: NotifierSwitch(dependencies.showRebuilds),
        ),
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.location_circle),
          title: const Text('Бейдж «где мы»'),
          trailing: NotifierSwitch(dependencies.showRouteBadge),
        ),
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.arrow_branch),
          title: const Text('Навигация'),
          additionalInfo: Text(context.navigation.name),
        ),
        CupertinoListTile(
          leading: const SettingsIcon(CupertinoIcons.device_laptop),
          title: const Text('Платформа'),
          additionalInfo: Text(kIsWeb ? 'веб' : defaultTargetPlatform.name),
        ),
      ],
    );
  }
}

/// Аватар с инициалами, имя и статус.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.name});

  final String? name;

  String get _initials {
    final words = (name ?? 'Гость').trim().split(RegExp(r'\s+'));
    return words.take(2).map((w) => w.isEmpty ? '' : w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.palette.raised,
              shape: BoxShape.circle,
              border: Border.all(color: context.palette.line),
            ),
            child: Text(_initials, style: context.text.lead),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name ?? 'Гость', style: context.text.lead, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                SectionLabel(name == null ? 'вы не вошли' : 'покупатель'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Заказы — закрыты guard'ом, без входа сюда не попасть.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  static const _orders = [
    ('№ 1042', '2 вещи · 24 980 ₽', 'в пути'),
    ('№ 1017', '1 вещь · 5 990 ₽', 'получен'),
    ('№ 0998', '3 вещи · 14 470 ₽', 'получен'),
  ];

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    return ShopPage(
      title: 'Заказы',
      children: [
        Padding(
          padding: const EdgeInsets.only(top: Space.s, bottom: Space.l),
          child: Text('Доступно после входа · ${session.name ?? '—'}', style: context.text.muted),
        ),
        SettingsGroup(
          title: 'последние',
          children: [
            for (final (number, summary, status) in _orders)
              CupertinoListTile(
                leading: const SettingsIcon(CupertinoIcons.cube_box),
                title: Text(number),
                subtitle: Text(summary),
                trailing: OrderStatus(status),
              ),
          ],
        ),
      ],
    );
  }
}

/// Статус заказа: «получен» — зелёный (получилось), «в пути» — акцент.
class OrderStatus extends StatelessWidget {
  const OrderStatus(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = status == 'получен' ? context.palette.success : context.palette.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(
        status,
        style: context.text.caption.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Логин. `from` — куда вернуться после входа (из адреса: /login?from=/profile/orders).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.from});

  final String? from;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController(text: 'Студент');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    SessionScope.read(context).signIn(_name.text);
    context.navigation.finishLogin(from: widget.from);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Вход'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: context.navigation.back,
          child: const Text('Отмена'),
        ),
        border: Border(bottom: BorderSide(color: context.palette.line, width: 0.5)),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.l),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _formMaxWidth),
              child: _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  static const _formMaxWidth = 400.0;

  Widget _buildForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('guard'),
        const SizedBox(height: Space.s),
        Text('Заказы — только после входа', style: context.text.headline),
        const SizedBox(height: Space.s),
        Text('после входа вернёмся на ${widget.from ?? AppTab.profile.path}', style: context.text.label),
        const SizedBox(height: Space.l),
        CupertinoTextField(
          controller: _name,
          placeholder: 'Имя',
          padding: const EdgeInsets.all(Space.m),
          style: context.text.body,
          decoration: BoxDecoration(
            color: context.palette.raised,
            border: Border.all(color: context.palette.line, width: 0.5),
            borderRadius: BorderRadius.circular(Radii.tile),
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: Space.m),
        CupertinoButton.filled(
          onPressed: _submit,
          borderRadius: BorderRadius.circular(Radii.tile),
          child: const Text('Войти', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// 404: адрес, который никто не узнал.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('404', style: context.text.title.copyWith(fontSize: 96, letterSpacing: -4)),
              const SizedBox(height: Space.s),
              Text(location, style: context.text.label),
              const SizedBox(height: Space.m),
              Text('Такой страницы нет', style: context.text.lead),
              const SizedBox(height: Space.s),
              Text('Возможно, ссылка устарела или в адресе опечатка.', style: context.text.muted),
              const SizedBox(height: Space.l),
              CupertinoButton.filled(
                borderRadius: BorderRadius.circular(Radii.pill),
                padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                onPressed: () => context.navigation.openTab(AppTab.home),
                child: const Text('На главную', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

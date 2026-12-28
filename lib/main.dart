import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const MyFinanceApp());

const green = Color(0xFF087F5B);
const darkGreen = Color(0xFF075B43);
const mint = Color(0xFFE2F5ED);
const background = Color(0xFFF5F7F6);
const textGrey = Color(0xFF89938E);
const red = Color(0xFFE65B64);
const title = TextStyle(fontSize: 26, fontWeight: FontWeight.bold);
const subtitle = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);

const expenseCategories = ['Еда', 'Транспорт', 'Развлечения', 'Покупки', 'Здоровье', 'Другое'];
const incomeCategories = ['Работа', 'Стипендия', 'Подарок', 'Другое'];
const chartColors = [green, Color(0xFFFFA94D), Color(0xFF4DABF7), red, Color(0xFF9775FA), Color(0xFFADB5BD)];
const icons = {
  'Еда': Icons.restaurant_rounded,
  'Транспорт': Icons.directions_bus_rounded,
  'Развлечения': Icons.movie_outlined,
  'Покупки': Icons.shopping_bag_outlined,
  'Здоровье': Icons.favorite_border_rounded,
  'Работа': Icons.work_outline_rounded,
  'Стипендия': Icons.school_outlined,
  'Подарок': Icons.card_giftcard,
};

String money(double v) => '${v.toStringAsFixed(2)} €';

// Белая карточка
Widget card(Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        elevation: 1,
        borderRadius: BorderRadius.circular(20),
        child: Padding(padding: const EdgeInsets.all(18), child: child),
      ),
    );

// Сумма, которая плавно меняется
Widget animatedMoney(double value, TextStyle style) =>
    TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(money(v), style: style),
    );

class Transaction {
  final String title, category;
  final double amount;
  final bool isIncome;
  final DateTime date;
  Transaction(this.title, this.category, this.amount, this.isIncome, this.date);
}

class Goal {
  final String name;
  final double target;
  double saved;
  Goal(this.name, this.target, [this.saved = 0]);
}

class MyFinanceApp extends StatelessWidget {
  const MyFinanceApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'MyFinance',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
          scaffoldBackgroundColor: background,
        ),
        home: const MainScreen(),
      );
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int page = 0;
  final goals = <Goal>[Goal('Ноутбук', 900, 300)];
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  bool? filter; // null - все, true - доходы, false - расходы
  double budget = 500; // лимит расходов на месяц

  final transactions = <Transaction>[
    Transaction('Зарплата', 'Работа', 1500, true, DateTime.now()),
    Transaction('Продукты', 'Еда', 50, false, DateTime.now()),
    Transaction('Проезд', 'Транспорт', 30, false,
        DateTime.now().subtract(const Duration(days: 1))),
    Transaction('Кофе', 'Развлечения', 12, false,
        DateTime.now().subtract(const Duration(days: 3))),
    Transaction('Подработка', 'Работа', 200, true, DateTime.now()),
  ];

  double total(bool income) => transactions
      .where((t) => t.isIncome == income)
      .fold(0.0, (s, t) => s + t.amount);

  Future<void> add() async {
    final result = await showDialog<Transaction>(
        context: context, builder: (_) => const AddDialog());
    if (result != null) {
      setState(() {
        transactions.insert(0, result);
        transactions.sort((a, b) => b.date.compareTo(a.date));
      });
    }
  }

  Future<void> edit(Transaction old) async {
    final result = await showDialog<Transaction>(
        context: context, builder: (_) => AddDialog(old: old));
    if (result != null) {
      setState(() {
        transactions[transactions.indexOf(old)] = result;
        transactions.sort((a, b) => b.date.compareTo(a.date));
      });
    }
  }

  Widget tile(Transaction t) {
    final color = t.isIncome ? green : red;
    final d = '${t.date.day}.${t.date.month}.${t.date.year}';
    return Dismissible(
      key: ObjectKey(t),
      direction: DismissDirection.endToStart,
      background: const Align(
        alignment: Alignment.centerRight,
        child: Icon(Icons.delete_outline, color: red),
      ),
      onDismissed: (_) => setState(() => transactions.remove(t)),
      child: card(InkWell(onTap: () => edit(t), child: Row(children: [
        Icon(icons[t.category] ?? Icons.category_outlined, color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.title,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${t.category} • $d',
                  style: const TextStyle(color: textGrey, fontSize: 12)),
            ],
          ),
        ),
        Text('${t.isIncome ? '+' : '-'}${money(t.amount)}',
            style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ]))),
    );
  }

  Widget screen(List<Widget> children) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
        children: children,
      );

  Widget budgetCard() {
    final now = DateTime.now();
    final spent = transactions
        .where((t) =>
            !t.isIncome &&
            t.date.year == now.year &&
            t.date.month == now.month)
        .fold(0.0, (s, t) => s + t.amount);
    final over = spent > budget;
    return card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Бюджет на месяц', style: subtitle),
        const SizedBox(height: 10),
        Text('Потрачено ${money(spent)} из ${money(budget)}'),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: math.min(spent / budget, 1.0),
          minHeight: 12,
          color: over ? red : green,
          backgroundColor: background,
          borderRadius: BorderRadius.circular(12),
        ),
        if (over)
          Text('Лимит превышен на ${money(spent - budget)}',
              style: const TextStyle(color: red)),
        Slider(
          value: budget,
          min: 50,
          max: 3000,
          divisions: 59,
          label: money(budget),
          onChanged: (v) => setState(() => budget = v),
        ),
      ],
    ));
  }

  Widget dailyChart() {
    final now = DateTime.now();
    final days = [
      for (int i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i)
    ];
    final sums = [
      for (final d in days)
        transactions
            .where((t) => !t.isIncome && DateUtils.isSameDay(t.date, d))
            .fold(0.0, (s, t) => s + t.amount)
    ];
    final top = sums.reduce(math.max);
    return card(Column(children: [
      const Text('Расходы за 7 дней', style: subtitle),
      const SizedBox(height: 16),
      SizedBox(
        height: 180,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int i = 0; i < 7; i++)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(sums[i].toStringAsFixed(0)),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0,
                          end: top == 0 ? 0 : sums[i] / top * 130),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, h, __) => Container(
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: green,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    Text('${days[i].day}.${days[i].month}',
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ]));
  }

  // Операции выбранного месяца
  List<Transaction> get monthList => transactions
      .where((t) => t.date.year == month.year && t.date.month == month.month)
      .toList();

  bool get isCurrentMonth =>
      month.year == DateTime.now().year &&
      month.month == DateTime.now().month;

  // Окно быстрого выбора года и месяца
  Future<void> pickMonth(List<String> names) async {
    final now = DateTime.now();
    int year = month.year;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, update) => AlertDialog(
          title: DropdownButton<int>(
            value: year,
            isExpanded: true,
            menuMaxHeight: 300,
            items: [
              for (int y = now.year; y >= math.min(2020, month.year); y--)
                DropdownMenuItem(value: y, child: Text('$y год')),
            ],
            onChanged: (v) => update(() => year = v!),
          ),
          content: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int m = 1; m <= 12; m++)
                  ChoiceChip(
                    label: Text(names[m - 1]),
                    selected: year == month.year && m == month.month,
                    // будущие месяцы выбрать нельзя
                    onSelected: year == now.year && m > now.month
                        ? null
                        : (_) => Navigator.pop(
                            dialogContext, DateTime(year, m)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null) setState(() => month = picked);
  }

  // Стрелки переключения месяца
  Widget monthSwitcher() {
    const names = [
      'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
      'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(
              () => month = DateTime(month.year, month.month - 1)),
        ),
        TextButton.icon(
          icon: const Icon(Icons.calendar_month),
          label: Text('${names[month.month - 1]} ${month.year}',
              style: subtitle),
          onPressed: () => pickMonth(names),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: isCurrentMonth
              ? null
              : () => setState(
                  () => month = DateTime(month.year, month.month + 1)),
        ),
      ],
    );
  }

  // Если goal == null, создаём новую цель, иначе пополняем
  Future<void> goalDialog([Goal? goal]) async {
    var name = '';
    var sum = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(goal == null ? 'Новая цель' : 'Пополнить: ${goal.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (goal == null)
              TextField(
                decoration: const InputDecoration(labelText: 'Название'),
                onChanged: (v) => name = v,
              ),
            TextField(
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Сумма (€)'),
              onChanged: (v) => sum = v,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final amount = double.tryParse(sum.trim().replaceAll(',', '.'));
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        (goal == null && name.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Не сохранено: проверьте название и сумму')));
      return;
    }
    setState(() {
      if (goal == null) {
        goals.add(Goal(name.trim(), amount));
      } else {
        goal.saved += amount;
      }
    });
  }

  Widget goalsCard() => card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Цели накоплений', style: subtitle),
          for (final g in goals) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text(g.name)),
              IconButton(
                  icon: const Icon(Icons.add_circle, color: green),
                  onPressed: () => goalDialog(g)),
              IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => goals.remove(g))),
            ]),
            LinearProgressIndicator(
              value: math.min(g.saved / g.target, 1.0),
              minHeight: 10,
              color: green,
              backgroundColor: background,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 6),
            Text(g.saved >= g.target
                ? 'Цель достигнута 🎉'
                : '${money(g.saved)} из ${money(g.target)}'),
          ],
          TextButton.icon(
              onPressed: () => goalDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Новая цель')),
        ],
      ));

  Widget home() {
    const white = TextStyle(color: Colors.white, fontSize: 15);
    return screen([
      const Text('MyFinance', style: title),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.only(bottom: 24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [green, darkGreen]),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Общий баланс', style: white),
            animatedMoney(total(true) - total(false),
                white.copyWith(fontSize: 34, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text('↓ Доходы: ${money(total(true))}', style: white),
            Text('↑ Расходы: ${money(total(false))}', style: white),
          ],
        ),
      ),
      budgetCard(),
      goalsCard(),
      const Text('Все операции', style: subtitle),
      const SizedBox(height: 12),
      if (transactions.isEmpty) const Text('Пока нет операций'),
      ...transactions.map(tile),
    ]);
  }

  Widget history() {
    final list = monthList
        .where((t) => filter == null || t.isIncome == filter)
        .toList();
    return screen([
      const Text('История операций', style: title),
      const Text('Нажмите, чтобы изменить. Смахните влево, чтобы удалить',
          style: TextStyle(color: textGrey)),
      monthSwitcher(),
      Wrap(spacing: 8, children: [
        for (final (name, value) in [
          ('Все', null),
          ('Доходы', true),
          ('Расходы', false)
        ])
          ChoiceChip(
            label: Text(name),
            selected: filter == value,
            onSelected: (_) => setState(() => filter = value),
          ),
      ]),
      const SizedBox(height: 16),
      if (list.isEmpty) const Text('Пока нет операций'),
      ...list.map(tile),
    ]);
  }

  Widget bar(String name, double amount, double max, Color color) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$name: ${money(amount)}'),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: max == 0 ? 0 : amount / max),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 12,
                color: color,
                backgroundColor: background,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      );

  Widget statistics() {
    final sums = <String, double>{};
    for (final t in monthList.where((t) => !t.isIncome)) {
      sums[t.category] = (sums[t.category] ?? 0) + t.amount;
    }
    final entries = sums.entries.toList();
    double monthTotal(bool isIncome) => monthList
        .where((t) => t.isIncome == isIncome)
        .fold(0.0, (s, t) => s + t.amount);
    final income = monthTotal(true), expense = monthTotal(false);
    final max = math.max(income, expense);

    return screen([
      const Text('Статистика', style: title),
      monthSwitcher(),
      const SizedBox(height: 12),
      card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Доходы и расходы', style: subtitle),
          bar('Доходы', income, max, green),
          bar('Расходы', expense, max, red),
        ],
      )),
      if (isCurrentMonth) dailyChart(),
      card(Column(children: [
        const Text('Расходы по категориям', style: subtitle),
        const SizedBox(height: 20),
        if (entries.isEmpty)
          const Text('Пока нет расходов')
        else
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1200),
            curve: Curves.easeOutCubic,
            builder: (_, progress, __) => CustomPaint(
              size: const Size(190, 190),
              painter: PiePainter(
                  entries.map((e) => e.value).toList(), progress),
            ),
          ),
        const SizedBox(height: 20),
        for (int i = 0; i < entries.length; i++)
          Row(children: [
            Icon(Icons.circle,
                size: 12, color: chartColors[i % chartColors.length]),
            const SizedBox(width: 10),
            Expanded(child: Text(entries[i].key)),
            Text('${(entries[i].value / expense * 100).toStringAsFixed(1)}%  '
                '${money(entries[i].value)}'),
          ]),
      ])),
      card(Text(income >= expense
          ? '💡 Расходы не превышают доходы.'
          : '💡 Ваши расходы превышают доходы.')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween(begin: const Offset(0.04, 0), end: Offset.zero)
                      .animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(page),
            child: [home, history, statistics][page](),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (i) => setState(() => page = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Главная'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long), label: 'История'),
          NavigationDestination(
              icon: Icon(Icons.pie_chart), label: 'Статистика'),
        ],
      ),
    );
  }
}

class AddDialog extends StatefulWidget {
  final Transaction? old; // null - новая операция
  const AddDialog({super.key, this.old});

  @override
  State<AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<AddDialog> {
  final nameController = TextEditingController();
  final amountController = TextEditingController();
  bool isIncome = false;
  DateTime date = DateTime.now();
  String category = expenseCategories.first;
  String? error;

  @override
  void initState() {
    super.initState();
    final old = widget.old;
    if (old != null) {
      nameController.text = old.title;
      amountController.text = old.amount.toString();
      isIncome = old.isIncome;
      category = old.category;
      date = old.date;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    amountController.dispose();
    super.dispose();
  }

  void save() {
    final name = nameController.text.trim();
    final amount = double.tryParse(
        amountController.text.trim().replaceAll(',', '.'));
    if (name.isEmpty || amount == null || !amount.isFinite || amount <= 0) {
      setState(() => error = 'Введите название и корректную сумму');
      return;
    }
    Navigator.pop(context,
        Transaction(name, category, amount, isIncome, date));
  }

  @override
  Widget build(BuildContext context) {
    final categories = isIncome ? incomeCategories : expenseCategories;
    return AlertDialog(
      title: Text(widget.old == null ? 'Новая операция' : 'Изменить операцию'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Расход')),
                ButtonSegment(value: true, label: Text('Доход')),
              ],
              selected: {isIncome},
              onSelectionChanged: (s) => setState(() {
                isIncome = s.first;
                category = isIncome
                    ? incomeCategories.first
                    : expenseCategories.first;
              }),
            ),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Название'),
            ),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Сумма (€)'),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(isIncome),
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Категория'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => category = v!,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text('Дата: ${date.day}.${date.month}.${date.year}'),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (picked != null && mounted) {
                  setState(() => date = picked);
                }
              },
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!, style: const TextStyle(color: red)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена')),
        FilledButton(onPressed: save, child: Text(widget.old == null ? 'Добавить' : 'Сохранить')),
      ],
    );
  }
}

class PiePainter extends CustomPainter {
  final List<double> values;
  final double progress;
  PiePainter(this.values, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    double start = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * progress;
      canvas.drawArc(Offset.zero & size, start, sweep, true,
          Paint()..color = chartColors[i % chartColors.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(PiePainter old) => true;
}

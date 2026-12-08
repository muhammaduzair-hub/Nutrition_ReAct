import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../widgets/stat_card.dart';

String _n(num v) => NumberFormat.decimalPattern().format(v.round());

double _ratio(double value, double target) =>
    target > 0 ? (value / target).clamp(0.0, 1.0) : 0.0;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().getDashboard();
  }

  void _reload() => setState(() => _future = ApiService().getDashboard());

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          child: FutureBuilder<Map<String, dynamic>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(
                        semanticsLabel: 'Loading dashboard'),
                  ),
                );
              }
              final error = snapshot.error;
              if (error is ApiException && error.statusCode == 401) {
                // Session is gone: the app root swaps back to the login screen.
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => ApiService().logout());
                return const SizedBox.shrink();
              }
              if (error != null) return _buildError(context, error);
              return _buildData(context, snapshot.data!);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final scheme = Theme.of(context).colorScheme;
    final message = error is ApiException
        ? error.message
        : 'Cannot reach server. Check your connection and try again.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _reload, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _buildData(BuildContext context, Map<String, dynamic> data) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);

    final targets = data['targets'] as Map<String, dynamic>;
    final totals = data['totals'] as Map<String, dynamic>;
    final recent = (data['recent'] as List).cast<Map<String, dynamic>>();
    final calories = (totals['calories'] as num).toDouble();
    final calorieTarget = (targets['calories'] as num).toDouble();
    final protein = (totals['protein_g'] as num).toDouble();
    final proteinTarget = (targets['protein_g'] as num).toDouble();

    final hour = DateTime.now().hour;
    final salutation = hour < 12
        ? 'Good morning'
        : hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    final name = (data['name'] as String).trim();
    final greeting =
        name.isEmpty ? salutation : '$salutation, ${name.split(RegExp(r'\s+')).first}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat('EEE, d MMM').format(DateTime.now()),
                      style: muted),
                  Text(greeting, style: text.headlineMedium),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: _reload,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _CalorieRing(consumed: calories, target: calorieTarget),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Calories', style: muted),
                      Text('${_n(calories)} / ${_n(calorieTarget)}',
                          style: text.headlineSmall),
                      const SizedBox(height: 12),
                      Text(
                        'Protein · ${_n(protein)}g / ${_n(proteinTarget)}g',
                        style: muted,
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        label:
                            'Protein ${_n(protein)} of ${_n(proteinTarget)} grams',
                        excludeSemantics: true,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _ratio(protein, proteinTarget),
                            minHeight: 8,
                            color: scheme.tertiary,
                            backgroundColor: scheme.tertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Carbs',
                value: '${_n(totals['carbs_g'] as num)}g',
                icon: Icons.grain,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Fat',
                value: '${_n(totals['fat_g'] as num)}g',
                icon: Icons.water_drop,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recent activity', style: text.titleLarge),
                const SizedBox(height: 12),
                if (recent.isEmpty)
                  _buildEmpty(context)
                else
                  for (final item in recent) _buildActivityRow(context, item),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildCoachTip(context),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Icon(Icons.event_available, size: 32, color: scheme.onSurfaceVariant),
            const SizedBox(height: 8),
            Text('Nothing logged today',
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              'Log a meal or workout in the Logging tab.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityRow(BuildContext context, Map<String, dynamic> item) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isMeal = item['kind'] == 'meal';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor:
                isMeal ? scheme.tertiaryContainer : scheme.primaryContainer,
            child: Icon(
              isMeal ? Icons.restaurant : Icons.fitness_center,
              size: 20,
              color: isMeal
                  ? scheme.onTertiaryContainer
                  : scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['title'] as String,
                    style:
                        text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                Text(item['detail'] as String,
                    style: text.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoachTip(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_awesome, color: scheme.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('Preview',
                      style: text.labelMedium?.copyWith(
                          color: scheme.primary, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 8),
                Text(
                  'You\'re on track! Consider adding 30g more protein to meet your daily goal. Try adding Greek yogurt or chicken breast to your next meal.',
                  style: text.bodyLarge?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieRing extends StatelessWidget {
  final double consumed;
  final double target;

  const _CalorieRing({required this.consumed, required this.target});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final over = target > 0 && consumed > target;
    final diff = (target - consumed).abs();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 600);

    return Semantics(
      label: 'Calories ${_n(consumed)} of ${_n(target)}, '
          '${_n(diff)} ${over ? 'over' : 'left'}',
      excludeSemantics: true,
      child: SizedBox(
        width: 96,
        height: 96,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _ratio(consumed, target)),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => SizedBox.expand(
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 10,
                  strokeCap: StrokeCap.round,
                  backgroundColor: scheme.primaryContainer,
                  color: over ? scheme.error : scheme.primary,
                ),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: over
                  ? [
                      Icon(Icons.warning_amber_rounded,
                          size: 18, color: scheme.error),
                      Text('${_n(diff)} over',
                          style: text.titleLarge
                              ?.copyWith(color: scheme.error, fontSize: 18)),
                    ]
                  : [
                      Text(_n(diff), style: text.headlineSmall),
                      Text('kcal left',
                          style: text.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}

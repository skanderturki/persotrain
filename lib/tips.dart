/// Optional one-off tips through Google Play billing. Tips unlock nothing:
/// every feature stays free. Payment details never reach the app.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'l10n.dart';

/// Consumable in-app products to create in Play Console (Monetize →
/// Products → In-app products), in this order.
const tipIds = ['tip_small', 'tip_medium', 'tip_large'];

const tipNames = {
  'tip_small': 'Small tip',
  'tip_medium': 'Medium tip',
  'tip_large': 'Large tip',
};

enum TipEvent { thanks, pending, failed, canceled }

class TipProduct {
  final String id;

  /// Price as Google Play shows it, in the user's currency.
  final String price;
  const TipProduct(this.id, this.price);
}

abstract class TipStore {
  /// False when the app was not installed from Google Play (or billing is
  /// unavailable on this phone).
  Future<bool> available();

  /// The tips set up in Play Console, in [tipIds] order.
  Future<List<TipProduct>> products();

  Future<void> buy(String id);

  Stream<TipEvent> get events;
}

class PlayTipStore implements TipStore {
  InAppPurchase get _iap => InAppPurchase.instance;
  final _events = StreamController<TipEvent>.broadcast();
  final _details = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Listens from app start, so a payment that completes later (pending
  /// cards, for example) is still acknowledged.
  void start() {
    _sub ??= _iap.purchaseStream.listen(
      _onPurchases,
      onError: (_) => _events.add(TipEvent.failed),
    );
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (!tipIds.contains(p.productID)) continue;
      _events.add(switch (p.status) {
        PurchaseStatus.pending => TipEvent.pending,
        PurchaseStatus.purchased || PurchaseStatus.restored => TipEvent.thanks,
        PurchaseStatus.error => TipEvent.failed,
        PurchaseStatus.canceled => TipEvent.canceled,
      });
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  @override
  Future<bool> available() async {
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<TipProduct>> products() async {
    final r = await _iap.queryProductDetails(tipIds.toSet());
    for (final d in r.productDetails) {
      _details[d.id] = d;
    }
    return [
      for (final id in tipIds)
        if (_details[id] != null) TipProduct(id, _details[id]!.price),
    ];
  }

  @override
  Future<void> buy(String id) async {
    start();
    final d = _details[id];
    if (d == null) return;
    // Consumed automatically, so the same tip can be given again.
    await _iap.buyConsumable(purchaseParam: PurchaseParam(productDetails: d));
  }

  @override
  Stream<TipEvent> get events => _events.stream;
}

class TipJar {
  /// Replaced by a fake in tests.
  static TipStore store = PlayTipStore();

  /// Called once from main(); harmless where billing is missing.
  static void start() {
    final s = store;
    if (s is PlayTipStore) {
      try {
        s.start();
      } catch (_) {}
    }
  }
}

/// The "Support PersoTrain" page.
class TipsPage extends StatefulWidget {
  const TipsPage({super.key});

  @override
  State<TipsPage> createState() => _TipsPageState();
}

class _TipsPageState extends State<TipsPage> {
  bool _loading = true;
  bool _available = false;
  bool _busy = false;
  List<TipProduct> _products = const [];
  TipEvent? _last;
  StreamSubscription<TipEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = TipJar.store.events.listen((e) {
      if (mounted) {
        setState(() {
          _last = e;
          _busy = false;
        });
      }
    });
    _load();
  }

  Future<void> _load() async {
    final ok = await TipJar.store.available();
    var products = const <TipProduct>[];
    if (ok) {
      try {
        products = await TipJar.store.products();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _available = ok;
      _products = products;
      _loading = false;
    });
  }

  Future<void> _buy(TipProduct p) async {
    setState(() {
      _busy = true;
      _last = null;
    });
    try {
      await TipJar.store.buy(p.id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _last = TipEvent.failed;
        });
      }
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final message = switch (_last) {
      TipEvent.thanks => context.tr('Thank you for supporting PersoTrain!'),
      TipEvent.pending => context.tr(
        'Your payment is pending. Thank you for your support!',
      ),
      TipEvent.failed => context.tr('The payment did not go through.'),
      TipEvent.canceled || null => null,
    };

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Support PersoTrain'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Icon(Icons.volunteer_activism, size: 56, color: scheme.primary),
          const SizedBox(height: 16),
          Text(
            context.tr(
              'PersoTrain is free, with no ads and no tracking. If it helps '
              'you, you can leave a one-off tip. Tips unlock nothing: every '
              'feature stays free for everyone.',
            ),
            textAlign: TextAlign.center,
            style: t.bodyLarge,
          ),
          const SizedBox(height: 24),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (!_available)
            _Note(
              context.tr(
                'Tips are available when PersoTrain is installed from '
                'Google Play.',
              ),
            )
          else if (_products.isEmpty)
            _Note(context.tr('Tips are not available right now.'))
          else
            for (final p in _products)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: _busy ? null : () => _buy(p),
                  child: Row(
                    children: [
                      Expanded(child: Text(context.tr(tipNames[p.id]!))),
                      Text(
                        p.price,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          if (message != null) ...[
            const SizedBox(height: 8),
            _Note(message, strong: _last == TipEvent.thanks),
          ],
          const SizedBox(height: 16),
          Text(
            context.tr(
              'Payments are handled by Google Play. PersoTrain never sees '
              'your payment details.',
            ),
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  final bool strong;
  const _Note(this.text, {this.strong = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: strong ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: strong ? scheme.onPrimaryContainer : scheme.onSurface,
        ),
      ),
    );
  }
}

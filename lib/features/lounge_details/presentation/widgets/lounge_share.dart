import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:share_plus/share_plus.dart';

/// Shares the lounge name and address. Failures are swallowed on purpose: a
/// dismissed or unavailable share sheet must never interrupt browsing.
Future<void> shareLounge(LoungeModel lounge) async {
  final location = (lounge.address ?? '').trim();
  final message = location.isEmpty ? lounge.name : '${lounge.name} · $location';
  try {
    await SharePlus.instance.share(ShareParams(text: message));
  } on Object {
    return;
  }
}

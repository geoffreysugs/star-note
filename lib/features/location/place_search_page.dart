import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/geo/place_search.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'site_controller.dart';

/// Finds a place by name and returns the chosen [PlaceResult].
///
/// A search is sent only when the user submits (Enter or the button), never
/// while typing, as the Nominatim usage policy asks.
class PlaceSearchPage extends StatefulWidget {
  const PlaceSearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<PlaceSearchPage> createState() => _PlaceSearchPageState();
}

enum _Status { idle, searching, done, failed }

class _PlaceSearchPageState extends State<PlaceSearchPage> {
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  _Status _status = _Status.idle;
  PlaceSearchError? _error;
  List<PlaceResult> _results = const <PlaceResult>[];

  /// Answers to older searches are dropped when a newer one was sent.
  int _generation = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _language(BuildContext context) {
    final Locale l = Localizations.localeOf(context);
    return l.countryCode == null || l.countryCode!.isEmpty
        ? l.languageCode
        : '${l.languageCode}-${l.countryCode}';
  }

  Future<void> _search() async {
    final String q = NominatimPlaceSearch.normalize(_query.text);
    if (q.isEmpty || _status == _Status.searching) {
      return;
    }
    final NominatimPlaceSearch places = LocationScope.of(context).places;
    final int generation = ++_generation;
    setState(() {
      _status = _Status.searching;
      _error = null;
    });
    try {
      final List<PlaceResult> r = await places.search(
        q,
        language: _language(context),
      );
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _results = r;
        _status = _Status.done;
      });
    } on PlaceSearchException catch (e) {
      _fail(generation, e.error);
    } on Object {
      // Anything the client did not classify must still end the search,
      // or the page would stay on "Searching…" with the button disabled.
      _fail(generation, PlaceSearchError.badResponse);
    }
  }

  void _fail(int generation, PlaceSearchError error) {
    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      _results = const <PlaceResult>[];
      _error = error;
      _status = _Status.failed;
    });
  }

  String? _statusLine(AppLocalizations l10n) {
    switch (_status) {
      case _Status.idle:
        return null;
      case _Status.searching:
        return l10n.placeSearching;
      case _Status.done:
        return _results.isEmpty ? l10n.placeNoResults : null;
      case _Status.failed:
        return switch (_error) {
          PlaceSearchError.network => l10n.placeErrorNetwork,
          PlaceSearchError.refused => l10n.placeErrorRefused,
          _ => l10n.placeErrorResponse,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final String? status = _statusLine(l10n);
    final bool searching = _status == _Status.searching;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.placeSearchTitle)),
      body: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        key: const ValueKey<String>('placeQuery'),
                        controller: _query,
                        autofocus: widget.initialQuery.isEmpty,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: l10n.placeSearchField,
                          hintText: l10n.placeSearchHint,
                        ),
                        onSubmitted: (_) => unawaited(_search()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: TextButton(
                        key: const ValueKey<String>('placeSearchButton'),
                        onPressed: searching
                            ? null
                            : () => unawaited(_search()),
                        child: Text(l10n.placeSearchAction),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(l10n.placeSearchPrivacy, style: text.bodySmall),
              ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    status,
                    key: const ValueKey<String>('placeStatus'),
                    style: text.bodyMedium?.copyWith(
                      color: _status == _Status.failed ? p.signal : p.muted,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    for (final PlaceResult r in _results)
                      _ResultRow(
                        result: r,
                        onTap: () => Navigator.of(context).pop(r),
                      ),
                  ],
                ),
              ),
              Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  l10n.placeAttribution,
                  key: const ValueKey<String>('osmAttribution'),
                  style: text.bodySmall?.copyWith(color: p.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A found place: its short name, the full name below, then coordinates.
class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.result, required this.onTap});

  final PlaceResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(result.shortName, style: text.titleMedium),
              const SizedBox(height: 2),
              Text(
                result.displayName,
                style: text.bodySmall?.copyWith(color: p.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '${SkyFormat.latitude(result.latitudeDeg)}  '
                '${SkyFormat.longitude(result.longitudeDeg)}',
                style: sn.figures(size: 12, muted: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:fastphoto/models/media_models.dart';

enum TrayEdge { bottom, left, right, top }

enum PhotoFilter { all, unorganized, organized }

enum AlbumSort { smart, recent }

enum AppLanguage { system, chinese, english }

@immutable
class AppSettings {
  AppSettings({
    this.theme = ThemeMode.system,
    this.language = AppLanguage.system,
    this.edge = TrayEdge.bottom,
    this.albumColumns = 3,
    this.photoColumns = 3,
    this.groupByDate = true,
    this.showLocation = false,
    this.copy = false,
    this.resolveAddress = true,
    List<String> sourceKeys = const [],
    List<String> targetKeys = const [],
    Map<String, bool> albumRules = const {},
    this.albumSort = AlbumSort.smart,
    this.hideTechnical = false,
    List<String> excludedTargets = const [],
    Map<String, int> recentTargets = const {},
    List<SortPlan> plans = const [],
    bool? sourceAll,
    bool? targetAll,
    this.tutorialSeen = false,
  }) : sourceKeys = List.unmodifiable(sourceKeys),
       targetKeys = List.unmodifiable(targetKeys),
       albumRules = Map.unmodifiable(albumRules),
       excludedTargets = List.unmodifiable(excludedTargets),
       recentTargets = Map.unmodifiable(recentTargets),
       plans = List.unmodifiable(plans),
       sourceAll = sourceAll ?? sourceKeys.isEmpty,
       targetAll = targetAll ?? targetKeys.isEmpty;

  final ThemeMode theme;
  final AppLanguage language;
  Locale? get locale => switch (language) {
    AppLanguage.system => null,
    AppLanguage.chinese => const Locale('zh'),
    AppLanguage.english => const Locale('en'),
  };
  final TrayEdge edge;
  final int albumColumns, photoColumns;
  final bool groupByDate, showLocation, copy;
  final bool sourceAll, targetAll, tutorialSeen;
  final bool resolveAddress, hideTechnical;
  final List<String> sourceKeys, targetKeys, excludedTargets;
  final Map<String, bool> albumRules;
  final Map<String, int> recentTargets;
  final AlbumSort albumSort;
  final List<SortPlan> plans;
  List<SortPlan> get availablePlans => [SortPlan.defaultPlan(), ...plans];

  AppSettings copyWith({
    ThemeMode? theme,
    AppLanguage? language,
    TrayEdge? edge,
    int? albumColumns,
    int? photoColumns,
    bool? groupByDate,
    bool? showLocation,
    bool? copy,
    bool? resolveAddress,
    List<String>? sourceKeys,
    List<String>? targetKeys,
    Map<String, bool>? albumRules,
    AlbumSort? albumSort,
    bool? hideTechnical,
    List<String>? excludedTargets,
    Map<String, int>? recentTargets,
    List<SortPlan>? plans,
    bool? sourceAll,
    bool? targetAll,
    bool? tutorialSeen,
  }) => AppSettings(
    theme: theme ?? this.theme,
    language: language ?? this.language,
    edge: edge ?? this.edge,
    albumColumns: albumColumns ?? this.albumColumns,
    photoColumns: photoColumns ?? this.photoColumns,
    groupByDate: groupByDate ?? this.groupByDate,
    showLocation: showLocation ?? this.showLocation,
    copy: copy ?? this.copy,
    resolveAddress: resolveAddress ?? this.resolveAddress,
    sourceKeys: sourceKeys ?? this.sourceKeys,
    targetKeys: targetKeys ?? this.targetKeys,
    albumRules: albumRules ?? this.albumRules,
    albumSort: albumSort ?? this.albumSort,
    hideTechnical: hideTechnical ?? this.hideTechnical,
    excludedTargets: excludedTargets ?? this.excludedTargets,
    recentTargets: recentTargets ?? this.recentTargets,
    plans: plans ?? this.plans,
    sourceAll: sourceAll ?? this.sourceAll,
    targetAll: targetAll ?? this.targetAll,
    tutorialSeen: tutorialSeen ?? this.tutorialSeen,
  );

  bool albumOrganized(String key) => albumRules[key] == true;

  bool isOrganized(Photo p) =>
      albumOrganized(p.albumKey) || p.copyAlbumKeys.any(albumOrganized);

  List<Album> destinations(List<Album> albums) {
    final targets = targetKeys.toSet();
    return sortedAlbums(
      albums
          .where(
            (a) =>
                a.isSupportedDestination &&
                (targetAll || targets.contains(a.key)) &&
                !excludedTargets.contains(a.key) &&
                !(hideTechnical && a.technical),
          )
          .toList(),
    );
  }

  List<Album> sortedAlbums(Iterable<Album> albums) =>
      sortAlbums(albums, sort: albumSort, recentTargets: recentTargets);

  SortPlan capturePlan(String name) => SortPlan(
    name: name,
    sources: sourceKeys,
    targets: targetKeys,
    sort: albumSort,
    hideTechnical: hideTechnical,
    excluded: excludedTargets,
    sourceAll: sourceAll,
    targetAll: targetAll,
  );

  AppSettings applyPlan(SortPlan plan) => copyWith(
    sourceKeys: plan.sources,
    targetKeys: plan.targets,
    sourceAll: plan.sourceAll,
    targetAll: plan.targetAll,
    albumSort: plan.sort,
    hideTechnical: plan.hideTechnical,
    excludedTargets: plan.excluded,
  );

  factory AppSettings.fromMap(Map<Object?, Object?> m) => AppSettings(
    language: AppLanguage.values.firstWhere(
      (e) => e.name == m['language'],
      orElse: () => AppLanguage.system,
    ),
    theme: ThemeMode.values.firstWhere(
      (e) => e.name == m['theme'],
      orElse: () => ThemeMode.system,
    ),
    edge: TrayEdge.values.firstWhere(
      (e) => e.name == m['edge'],
      orElse: () => TrayEdge.bottom,
    ),
    albumColumns: ((m['albumColumns'] as num?)?.toInt() ?? 3).clamp(2, 4),
    photoColumns: ((m['photoColumns'] as num?)?.toInt() ?? 3).clamp(2, 6),
    groupByDate: m['groupByDate'] != false,
    showLocation: m['showLocation'] == true,
    copy: m['copy'] == true,
    sourceAll: m['sourceAll'] as bool? ?? _strings(m['sourceKeys']).isEmpty,
    targetAll: m['targetAll'] as bool? ?? _strings(m['targetKeys']).isEmpty,
    tutorialSeen: m['tutorialSeen'] == true,
    resolveAddress: m['resolveAddress'] != false,
    sourceKeys: _strings(m['sourceKeys']),
    targetKeys: _strings(m['targetKeys']),
    excludedTargets: _strings(m['excludedTargets']),
    albumRules: (m['albumRules'] as Map? ?? {}).map(
      (k, v) => MapEntry(k.toString(), v == true),
    ),
    recentTargets: (m['recentTargets'] as Map? ?? {}).map(
      (k, v) => MapEntry(k.toString(), (v as num).toInt()),
    ),
    albumSort: AlbumSort.values.firstWhere(
      (e) => e.name == m['albumSort'],
      orElse: () => AlbumSort.smart,
    ),
    hideTechnical: m['hideTechnical'] == true,
    plans: (m['plans'] as List? ?? [])
        .map((e) => SortPlan.fromMap(e as Map))
        .toList(),
  );

  Map<String, Object> toMap() => {
    'language': language.name,
    'theme': theme.name,
    'edge': edge.name,
    'albumColumns': albumColumns,
    'photoColumns': photoColumns,
    'groupByDate': groupByDate,
    'showLocation': showLocation,
    'copy': copy,
    'sourceAll': sourceAll,
    'targetAll': targetAll,
    'tutorialSeen': tutorialSeen,
    'resolveAddress': resolveAddress,
    'sourceKeys': List.of(sourceKeys),
    'targetKeys': List.of(targetKeys),
    'albumRules': Map.of(albumRules),
    'albumSort': albumSort.name,
    'hideTechnical': hideTechnical,
    'excludedTargets': List.of(excludedTargets),
    'recentTargets': Map.of(recentTargets),
    'plans': plans.map((p) => p.toMap()).toList(),
  };
}

List<Album> sortAlbums(
  Iterable<Album> albums, {
  required AlbumSort sort,
  required Map<String, int> recentTargets,
}) {
  final result = albums.toList();
  final sortKeys = {
    for (final album in result)
      album.key: (album.sortName.isEmpty ? album.name : album.sortName)
          .toLowerCase(),
  };
  result.sort((a, b) {
    if (a.technical != b.technical) return a.technical ? 1 : -1;
    if (sort == AlbumSort.recent) {
      final am = recentTargets[a.key] ?? 0, bm = recentTargets[b.key] ?? 0;
      final cmp = (bm > b.updated ? bm : b.updated).compareTo(
        am > a.updated ? am : a.updated,
      );
      if (cmp != 0) return cmp;
    }
    if (a.chinese != b.chinese) return a.chinese ? -1 : 1;
    final cmp = sortKeys[a.key]!.compareTo(sortKeys[b.key]!);
    return cmp != 0 ? cmp : a.key.compareTo(b.key);
  });
  return result;
}

List<String> _strings(Object? value) =>
    (value as List? ?? []).cast<String>().toSet().toList();

@immutable
class SortPlan {
  SortPlan({
    required this.name,
    required List<String> sources,
    required List<String> targets,
    this.sort = AlbumSort.smart,
    this.hideTechnical = false,
    List<String> excluded = const [],
    int? time,
    bool? sourceAll,
    bool? targetAll,
    this.builtin = false,
  }) : time = time ?? DateTime.now().millisecondsSinceEpoch,
       sources = List.unmodifiable(sources),
       targets = List.unmodifiable(targets),
       excluded = List.unmodifiable(excluded),
       sourceAll = sourceAll ?? sources.isEmpty,
       targetAll = targetAll ?? targets.isEmpty;

  factory SortPlan.defaultPlan() => SortPlan(
    name: '默认方案',
    sources: const [],
    targets: const [],
    time: 0,
    builtin: true,
  );

  final String name;
  final List<String> sources, targets, excluded;
  final AlbumSort sort;
  final bool hideTechnical;
  final bool sourceAll, targetAll, builtin;
  final int time;

  factory SortPlan.fromMap(Map m) => SortPlan(
    name: m['name'] as String? ?? '',
    sources: _strings(m['sources']),
    targets: _strings(m['targets']),
    excluded: _strings(m['excluded']),
    sort: AlbumSort.values.firstWhere(
      (e) => e.name == m['sort'],
      orElse: () => AlbumSort.smart,
    ),
    hideTechnical: m['hideTechnical'] == true,
    time: (m['time'] as num?)?.toInt() ?? 0,
    sourceAll: m['sourceAll'] as bool?,
    targetAll: m['targetAll'] as bool?,
  );

  Map<String, Object> toMap() => {
    'name': name,
    'sources': List.of(sources),
    'targets': List.of(targets),
    'sort': sort.name,
    'hideTechnical': hideTechnical,
    'excluded': List.of(excluded),
    'time': time,
    'sourceAll': sourceAll,
    'targetAll': targetAll,
  };
}

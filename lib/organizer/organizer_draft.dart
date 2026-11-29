import 'package:fastphoto/models/app_settings.dart';
import 'package:fastphoto/models/media_models.dart';

class OrganizerDraft {
  OrganizerDraft(AppSettings settings)
    : sourceKeys = List.of(settings.sourceKeys),
      targetKeys = List.of(settings.targetKeys),
      sourceAll = settings.sourceAll,
      targetAll = settings.targetAll,
      albumRules = Map.of(settings.albumRules),
      recentTargets = Map.of(settings.recentTargets),
      albumSort = settings.albumSort,
      hideTechnical = settings.hideTechnical,
      excludedTargets = List.of(settings.excludedTargets),
      plans = List.of(settings.plans);

  List<String> sourceKeys, targetKeys, excludedTargets;
  bool sourceAll, targetAll, hideTechnical;
  Map<String, bool> albumRules;
  final Map<String, int> recentTargets;
  AlbumSort albumSort;
  List<SortPlan> plans;

  List<SortPlan> get availablePlans => [SortPlan.defaultPlan(), ...plans];

  bool albumOrganized(String key) => albumRules[key] == true;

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

  void applyPlan(SortPlan plan) {
    sourceKeys = List.of(plan.sources);
    targetKeys = List.of(plan.targets);
    sourceAll = plan.sourceAll;
    targetAll = plan.targetAll;
    albumSort = plan.sort;
    hideTechnical = plan.hideTechnical;
    excludedTargets = List.of(plan.excluded);
  }

  AppSettings applyTo(AppSettings settings) => settings.copyWith(
    sourceKeys: sourceKeys,
    targetKeys: targetKeys,
    sourceAll: sourceAll,
    targetAll: targetAll,
    albumRules: albumRules,
    albumSort: albumSort,
    hideTechnical: hideTechnical,
    excludedTargets: excludedTargets,
    plans: plans,
  );
}

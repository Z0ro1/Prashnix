import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../profile/data/repositories/progress_repository.dart';
import '../../data/repositories/sync_service.dart';

part 'skill_tree_provider.g.dart';

enum NodeStatus { locked, active, completed }
enum NodeType { standard, milestone }

class SkillLessonSummary {
  final String id;
  final String title;
  final int orderIndex;

  const SkillLessonSummary({
    required this.id,
    required this.title,
    required this.orderIndex,
  });
}

class SkillNode {
  final String id;
  final String title;
  final String icon; // emoji or asset path
  final NodeStatus status;
  final NodeType type;
  final int completedLessons;
  final int totalLessons;
  final bool isIncomplete;
  final List<SkillLessonSummary> lessons;

  SkillNode({
    required this.id,
    required this.title,
    required this.icon,
    required this.status,
    required this.type,
    this.completedLessons = 0,
    required this.totalLessons,
    this.isIncomplete = false,
    this.lessons = const [],
  });

  SkillNode copyWith({
    String? id,
    String? title,
    String? icon,
    NodeStatus? status,
    NodeType? type,
    int? completedLessons,
    int? totalLessons,
    bool? isIncomplete,
    List<SkillLessonSummary>? lessons,
  }) {
    return SkillNode(
      id: id ?? this.id,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      status: status ?? this.status,
      type: type ?? this.type,
      completedLessons: completedLessons ?? this.completedLessons,
      totalLessons: totalLessons ?? this.totalLessons,
      isIncomplete: isIncomplete ?? this.isIncomplete,
      lessons: lessons ?? this.lessons,
    );
  }
}

class SkillUnit {
  final String id;
  final int unitNumber;
  final int sectionNumber;
  final String title;
  final String colorHex;
  final List<SkillNode> nodes;

  SkillUnit({
    required this.id,
    required this.unitNumber,
    required this.sectionNumber,
    required this.title,
    required this.colorHex,
    required this.nodes,
  });

  SkillUnit copyWith({
    String? id,
    int? unitNumber,
    int? sectionNumber,
    String? title,
    String? colorHex,
    List<SkillNode>? nodes,
  }) {
    return SkillUnit(
      id: id ?? this.id,
      unitNumber: unitNumber ?? this.unitNumber,
      sectionNumber: sectionNumber ?? this.sectionNumber,
      title: title ?? this.title,
      colorHex: colorHex ?? this.colorHex,
      nodes: nodes ?? this.nodes,
    );
  }
}

@Riverpod(keepAlive: true)
class SkillTreeNotifier extends _$SkillTreeNotifier {
  final ProgressRepository _repo = ProgressRepository();
  late final SyncService _syncService = SyncService(progressRepo: _repo);

  @override
  FutureOr<List<SkillUnit>> build() async {
    return _fetchUnitsFromSupabase();
  }

  Future<List<SkillUnit>> _fetchUnitsFromSupabase() async {
    List<dynamic> unitsData;
    List<dynamic> nodesData;
    List<dynamic> lessonsData;
    Map<String, String> allLocalStates;

    try {
      // Parallel concurrent execution: fetch tables, server progress, and local progress simultaneously
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;
      final unitsFuture = Supabase.instance.client
          .from('units')
          .select()
          .order('order_index', ascending: true);
      final nodesFuture = Supabase.instance.client
          .from('nodes')
          .select()
          .order('order_index', ascending: true);
      final lessonsFuture = Supabase.instance.client
          .from('lessons')
          .select()
          .order('order_index', ascending: true);
      final userProgressFuture = currentUserId != null
          ? Supabase.instance.client
              .from('user_progress')
              .select('node_id, completed_lessons, is_completed')
              .eq('user_id', currentUserId)
          : Future.value(<dynamic>[]);
      final localStatesFuture = _repo.getAllLocalStates();

      unitsData = await unitsFuture;
      nodesData = await nodesFuture;
      lessonsData = await lessonsFuture;
      final serverProgress = await userProgressFuture;
      allLocalStates = await localStatesFuture;

      // Cloud Reconciliation for Reinstallations & Fresh Devices:
      // If the app was reinstalled and SQLite was wiped, serverProgress guarantees
      // that the user's unlocked nodes and completed lessons are restored immediately!
      if (serverProgress.isNotEmpty) {
        final toSave = <String, String>{};
        for (final row in serverProgress) {
          final nId = row['node_id'] as String?;
          final cLessons = (row['completed_lessons'] as num?)?.toInt() ?? 0;
          final isComp = (row['is_completed'] as bool?) ?? false;
          if (nId != null) {
            final localLessons = int.tryParse(allLocalStates['progress_node_$nId'] ?? '0') ?? 0;
            if (cLessons > localLessons || isComp) {
              allLocalStates['progress_$nId'] = cLessons.toString();
              allLocalStates['status_$nId'] = isComp ? '1' : '0';
              allLocalStates['progress_node_$nId'] = cLessons.toString();
              allLocalStates['status_node_$nId'] = isComp ? '1' : '0';

              toSave['progress_$nId'] = cLessons.toString();
              toSave['status_$nId'] = isComp ? '1' : '0';
              toSave['progress_node_$nId'] = cLessons.toString();
              toSave['status_node_$nId'] = isComp ? '1' : '0';
            }
          }
        }
        if (toSave.isNotEmpty) {
          unawaited(_repo.saveLocalStateBatch(toSave));
        }
      }

      // Cache raw tables in background for offline warm startup
      unawaited(_repo.saveLocalState('cached_units_data', jsonEncode(unitsData)));
      unawaited(_repo.saveLocalState('cached_nodes_data', jsonEncode(nodesData)));
      unawaited(_repo.saveLocalState('cached_lessons_data', jsonEncode(lessonsData)));
    } catch (e) {
      debugPrint('[SkillTree] Network fetch failed, falling back to local cache: $e');
      final cachedUnits = await _repo.getLocalState('cached_units_data');
      final cachedNodes = await _repo.getLocalState('cached_nodes_data');
      final cachedLessons = await _repo.getLocalState('cached_lessons_data');
      allLocalStates = await _repo.getAllLocalStates();

      if (cachedUnits != null && cachedNodes != null && cachedLessons != null) {
        unitsData = jsonDecode(cachedUnits) as List<dynamic>;
        nodesData = jsonDecode(cachedNodes) as List<dynamic>;
        lessonsData = jsonDecode(cachedLessons) as List<dynamic>;
      } else {
        rethrow;
      }
    }

    return buildVisibleSkillTreeUnits(
      unitsData: unitsData,
      nodesData: nodesData,
      lessonsData: lessonsData,
      allLocalStates: allLocalStates,
    );
  }

  /// Builds learner-visible skill units containing ONLY Complete nodes (and units
  /// that have at least one Complete learning node), hiding Incomplete staging nodes.
  @visibleForTesting
  static List<SkillUnit> buildVisibleSkillTreeUnits({
    required List<dynamic> unitsData,
    required List<dynamic> nodesData,
    required List<dynamic> lessonsData,
    required Map<String, String> allLocalStates,
  }) {
    final units = <SkillUnit>[];

    // Group sorted lessons by node_id
    final Map<String, List<SkillLessonSummary>> lessonsByNode = {};
    for (final lesson in lessonsData) {
      final nodeId = lesson['node_id']?.toString();
      final lessonId = lesson['id']?.toString();
      if (nodeId == null || lessonId == null) continue;
      final list = lessonsByNode.putIfAbsent(nodeId, () => []);
      list.add(
        SkillLessonSummary(
          id: lessonId,
          title: lesson['title']?.toString() ?? 'Lesson ${list.length + 1}',
          orderIndex: (lesson['order_index'] as num?)?.toInt() ?? (list.length + 1),
        ),
      );
    }
    for (final list in lessonsByNode.values) {
      list.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    }

    for (int u = 0; u < unitsData.length; u++) {
      final unitRow = unitsData[u];
      final unitId = unitRow['id'] as String;
      final unitNodesData = nodesData
          .where((n) =>
              n['unit_id'] == unitId &&
              (n['node_type']?.toString().toLowerCase() ?? '') != 'weekly_test')
          .toList();

      final nodes = <SkillNode>[];

      for (int i = 0; i < unitNodesData.length; i++) {
        final nodeRow = unitNodesData[i];
        final nodeId = nodeRow['id'] as String;
        final rawNodeType = (nodeRow['node_type']?.toString() ?? '').trim().toLowerCase();
        final isMilestone = rawNodeType == 'milestone' || rawNodeType == 'reward';

        final nodeLessons = lessonsByNode[nodeId] ?? const [];
        final totalLessons = nodeLessons.isEmpty ? 1 : nodeLessons.length;
        final isIncomplete =
            rawNodeType == 'incomplete' || (!isMilestone && nodeLessons.length < 5);

        // Hide incomplete staging nodes from learner view
        if (!isMilestone && isIncomplete) {
          continue;
        }

        NodeStatus status;
        int completedLessons = 0;

        // Instant in-memory map lookup (0ms vs individual SQLite query)
        final savedLessonsStr = allLocalStates['progress_node_$nodeId'] ??
            allLocalStates['progress_$nodeId'];
        final savedStatusStr = allLocalStates['status_node_$nodeId'] ??
            allLocalStates['status_$nodeId'];

        if (savedLessonsStr != null) {
          completedLessons = (int.tryParse(savedLessonsStr) ?? 0).clamp(0, totalLessons);
          if (savedStatusStr == '1' && completedLessons >= totalLessons) {
            status = NodeStatus.completed;
          } else if (completedLessons > 0) {
            status = NodeStatus.active;
          } else {
            status = NodeStatus.locked;
          }
        } else {
          status = NodeStatus.locked;
        }

        nodes.add(SkillNode(
          id: nodeId,
          title: nodeRow['title'] ?? (isMilestone ? 'Unit Review' : 'Level ${nodes.length + 1}'),
          icon: nodeRow['icon_name'] ?? 'star',
          status: status,
          type: isMilestone ? NodeType.milestone : NodeType.standard,
          totalLessons: totalLessons,
          completedLessons: completedLessons,
          isIncomplete: false,
          lessons: nodeLessons,
        ));
      }

      // Skip units that have zero Complete learning nodes so learners never see empty unit banners
      final hasCompleteLearningNode = nodes.any((n) => n.type != NodeType.milestone);
      if (!hasCompleteLearningNode) {
        continue;
      }

      final nextUnitNumber = units.length + 1;
      units.add(SkillUnit(
        id: unitId,
        unitNumber: nextUnitNumber,
        sectionNumber: ((nextUnitNumber - 1) ~/ 5) + 1,
        title: unitRow['title'] ?? 'Unit $nextUnitNumber',
        colorHex: unitRow['theme_color'] ?? '#58CC02',
        nodes: nodes,
      ));
    }

    // Auto-unlock logic based on visible Complete node progression
    bool foundActive = false;
    for (int u = 0; u < units.length; u++) {
      for (int i = 0; i < units[u].nodes.length; i++) {
        if (units[u].nodes[i].status == NodeStatus.active ||
            units[u].nodes[i].status == NodeStatus.completed) {
          foundActive = true;
        }
      }
    }

    // If nothing is active (e.g. brand new user), unlock the first node of the first visible unit
    if (!foundActive && units.isNotEmpty && units[0].nodes.isNotEmpty) {
      units[0].nodes[0] = units[0].nodes[0].copyWith(status: NodeStatus.active);
    } else {
      // Unlock the next visible node after the last completed node
      for (int u = 0; u < units.length; u++) {
        for (int i = 0; i < units[u].nodes.length; i++) {
          if (units[u].nodes[i].status == NodeStatus.completed) {
            if (i + 1 < units[u].nodes.length) {
              if (units[u].nodes[i + 1].status == NodeStatus.locked) {
                units[u].nodes[i + 1] =
                    units[u].nodes[i + 1].copyWith(status: NodeStatus.active);
              }
            } else if (u + 1 < units.length && units[u + 1].nodes.isNotEmpty) {
              if (units[u + 1].nodes[0].status == NodeStatus.locked) {
                units[u + 1].nodes[0] =
                    units[u + 1].nodes[0].copyWith(status: NodeStatus.active);
              }
            }
          }
        }
      }
    }

    return units;
  }

  void completeLesson(String nodeId) {
    if (state.value == null) return;
    final updatedUnits = List<SkillUnit>.from(state.value!);
    
    bool foundAndUpdated = false;
    
    for (int u = 0; u < updatedUnits.length; u++) {
      final unit = updatedUnits[u];
      final nodeIndex = unit.nodes.indexWhere((n) => n.id == nodeId);
      
      if (nodeIndex != -1) {
        final updatedNodes = List<SkillNode>.from(unit.nodes);
        
        // Mark current lesson as completed
        final currentNode = updatedNodes[nodeIndex];
        final newCompletedLessons = currentNode.completedLessons + 1;
        
        if (newCompletedLessons >= currentNode.totalLessons) {
          // Node fully completed
          updatedNodes[nodeIndex] = currentNode.copyWith(
            completedLessons: currentNode.totalLessons,
            status: NodeStatus.completed
          );
          
          // Unlock next node
          if (nodeIndex + 1 < updatedNodes.length) {
            updatedNodes[nodeIndex + 1] = updatedNodes[nodeIndex + 1].copyWith(status: NodeStatus.active);
          } else if (u + 1 < updatedUnits.length) {
            // Next node is in the next unit
            final nextUnitNodes = List<SkillNode>.from(updatedUnits[u + 1].nodes);
            if (nextUnitNodes.isNotEmpty) {
              nextUnitNodes[0] = nextUnitNodes[0].copyWith(status: NodeStatus.active);
              updatedUnits[u + 1] = updatedUnits[u + 1].copyWith(nodes: nextUnitNodes);
            }
          }
        } else {
          // Fractional progress
          updatedNodes[nodeIndex] = currentNode.copyWith(completedLessons: newCompletedLessons);
        }
        
        updatedUnits[u] = unit.copyWith(nodes: updatedNodes);
        foundAndUpdated = true;
        
        // Sync to SQLite and Supabase
        _syncService.pushNodeProgress(
          nodeId, 
          updatedNodes[nodeIndex].completedLessons, 
          updatedNodes[nodeIndex].status == NodeStatus.completed
        );
        break;
      }
    }
    
    if (foundAndUpdated) {
      state = AsyncData(updatedUnits);
    }
  }

  void completeNode(String nodeId) {
    if (state.value == null) return;
    final updatedUnits = List<SkillUnit>.from(state.value!);
    
    bool foundAndUpdated = false;
    
    for (int u = 0; u < updatedUnits.length; u++) {
      final unit = updatedUnits[u];
      final nodeIndex = unit.nodes.indexWhere((n) => n.id == nodeId);
      
      if (nodeIndex != -1) {
        final updatedNodes = List<SkillNode>.from(unit.nodes);
        final currentNode = updatedNodes[nodeIndex];
        
        updatedNodes[nodeIndex] = currentNode.copyWith(
          completedLessons: currentNode.totalLessons,
          status: NodeStatus.completed
        );
        
        // Unlock next node
        if (nodeIndex + 1 < updatedNodes.length) {
          updatedNodes[nodeIndex + 1] = updatedNodes[nodeIndex + 1].copyWith(status: NodeStatus.active);
        } else if (u + 1 < updatedUnits.length) {
          final nextUnitNodes = List<SkillNode>.from(updatedUnits[u + 1].nodes);
          if (nextUnitNodes.isNotEmpty) {
            nextUnitNodes[0] = nextUnitNodes[0].copyWith(status: NodeStatus.active);
            updatedUnits[u + 1] = updatedUnits[u + 1].copyWith(nodes: nextUnitNodes);
          }
        }
        
        updatedUnits[u] = unit.copyWith(nodes: updatedNodes);
        foundAndUpdated = true;
        
        // Sync to SQLite and Supabase
        _syncService.pushNodeProgress(
          nodeId, 
          updatedNodes[nodeIndex].completedLessons, 
          updatedNodes[nodeIndex].status == NodeStatus.completed
        );
        break;
      }
    }
    
    if (foundAndUpdated) {
      state = AsyncData(updatedUnits);
    }
  }
}

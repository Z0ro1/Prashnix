import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prashnix/features/skill_tree/presentation/providers/skill_tree_provider.dart';

class _SeededSkillTreeNotifier extends SkillTreeNotifier {
  final List<SkillUnit> seed;
  _SeededSkillTreeNotifier(this.seed);

  @override
  FutureOr<List<SkillUnit>> build() => seed;
}

void main() {
  test('SkillNode distinguishes Complete vs Incomplete multi-subject lessons and promotes completion', () async {
    final incompleteNode = SkillNode(
      id: 'n_inc',
      title: 'पायाभूत संच 2',
      icon: 'clock',
      status: NodeStatus.active,
      type: NodeType.standard,
      completedLessons: 2,
      totalLessons: 3,
      isIncomplete: true,
      lessons: const [
        SkillLessonSummary(id: 'l1', title: 'Lesson 1: मराठी व्याकरण', orderIndex: 1),
        SkillLessonSummary(id: 'l2', title: 'Lesson 2: सामान्य ज्ञान व राज्यशास्त्र', orderIndex: 2),
        SkillLessonSummary(id: 'l3', title: 'Lesson 3: अंकगणित', orderIndex: 3),
      ],
    );

    final completeNode = SkillNode(
      id: 'n_comp',
      title: 'पायाभूत संच 1',
      icon: 'star',
      status: NodeStatus.completed,
      type: NodeType.standard,
      completedLessons: 5,
      totalLessons: 5,
      isIncomplete: false,
      lessons: const [
        SkillLessonSummary(id: 'c1', title: 'Lesson 1: मराठी व्याकरण', orderIndex: 1),
        SkillLessonSummary(id: 'c2', title: 'Lesson 2: सामान्य ज्ञान व राज्यशास्त्र', orderIndex: 2),
        SkillLessonSummary(id: 'c3', title: 'Lesson 3: अंकगणित', orderIndex: 3),
        SkillLessonSummary(id: 'c4', title: 'Lesson 4: बुद्धिमत्ता चाचणी', orderIndex: 4),
        SkillLessonSummary(id: 'c5', title: 'Lesson 5: संमिश्र महासराव (Boss)', orderIndex: 5),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        skillTreeProvider.overrideWith(
          () => _SeededSkillTreeNotifier([
            SkillUnit(
              id: 'u1',
              unitNumber: 1,
              sectionNumber: 1,
              title: 'Unit 1 • Foundation (Beginner)',
              colorHex: '#58CC02',
              nodes: [completeNode, incompleteNode],
            ),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    final units = await container.read(skillTreeProvider.future);
    expect(units.first.nodes.first.isIncomplete, isFalse);
    expect(units.first.nodes.first.lessons.length, equals(5));
    expect(units.first.nodes.last.isIncomplete, isTrue);
    expect(units.first.nodes.last.lessons.length, equals(3));

    final updated = incompleteNode.copyWith(
      completedLessons: 5,
      totalLessons: 5,
      isIncomplete: false,
    );
    expect(updated.isIncomplete, isFalse);
    expect(updated.totalLessons, equals(5));
  });

  test('buildVisibleSkillTreeUnits shows only Complete nodes and hides Incomplete nodes and empty units', () {
    final unitsData = [
      {'id': 'u1', 'title': 'Unit 1 • Foundation (Beginner)', 'theme_color': '#58CC02', 'order_index': 3},
      {'id': 'u1_p2', 'title': 'Unit 1 • Foundation (Beginner) • भाग 2', 'theme_color': '#58CC02', 'order_index': 4},
      {'id': 'u2', 'title': 'Unit 2 • Standard Practice', 'theme_color': '#1CB0F6', 'order_index': 5},
    ];
    final nodesData = [
      {'id': 'n1', 'unit_id': 'u1', 'title': 'पायाभूत संच 1', 'node_type': 'complete', 'icon_name': 'star', 'order_index': 1},
      {'id': 'n2', 'unit_id': 'u1', 'title': 'पायाभूत संच 2', 'node_type': 'incomplete', 'icon_name': 'clock', 'order_index': 2},
      {'id': 'n3', 'unit_id': 'u1_p2', 'title': 'पायाभूत संच 3', 'node_type': 'incomplete', 'icon_name': 'clock', 'order_index': 1},
      {'id': 'n4', 'unit_id': 'u2', 'title': 'मध्यम सराव संच 1', 'node_type': 'complete', 'icon_name': 'star', 'order_index': 1},
    ];
    final lessonsData = [
      for (int i = 1; i <= 5; i++)
        {'id': 'l_n1_$i', 'node_id': 'n1', 'title': 'Lesson $i', 'order_index': i},
      {'id': 'l_n2_1', 'node_id': 'n2', 'title': 'Lesson 1', 'order_index': 1},
      {'id': 'l_n3_1', 'node_id': 'n3', 'title': 'Lesson 1', 'order_index': 1},
      for (int i = 1; i <= 5; i++)
        {'id': 'l_n4_$i', 'node_id': 'n4', 'title': 'Lesson $i', 'order_index': i},
    ];

    final visibleUnits = SkillTreeNotifier.buildVisibleSkillTreeUnits(
      unitsData: unitsData,
      nodesData: nodesData,
      lessonsData: lessonsData,
      allLocalStates: {
        'progress_node_n1': '5',
        'status_node_n1': '1',
      },
    );

    expect(visibleUnits.length, equals(2));
    expect(visibleUnits[0].id, equals('u1'));
    expect(visibleUnits[0].unitNumber, equals(1));
    expect(visibleUnits[0].nodes.map((n) => n.id).toList(), equals(['n1']));
    expect(visibleUnits[0].nodes.first.status, equals(NodeStatus.completed));

    expect(visibleUnits[1].id, equals('u2'));
    expect(visibleUnits[1].unitNumber, equals(2));
    expect(visibleUnits[1].nodes.map((n) => n.id).toList(), equals(['n4']));
    // Completing n1 in Unit 1 unlocks n4 in Unit 2 cleanly when u1_p2 (incomplete-only) is hidden
    expect(visibleUnits[1].nodes.first.status, equals(NodeStatus.active));
  });
}

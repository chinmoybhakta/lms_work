

import 'package:learn_relay/core/utils/json.dart';

J demoSnapshot() {
  final now = DateTime.now().toUtc().toIso8601String();
  J course(
    String id,
    String title,
    String category,
    String instructor,
    String description,
    int count, {
    int price = 0,
  }) =>
      {
        'id': id,
        'title': title,
        'category': category,
        'instructorName': instructor,
        'description': description,
        'lessonCount': count,
        'price': price,
        'level': 'beginner',
        'status': 'published',
      };
  J lesson(String id, String c, String title, String content, int pos) => {
        'id': id,
        'courseId': c,
        'title': title,
        'type': 'article',
        'content': content,
        'position': pos,
        'isPreview': pos == 1,
        'isLocked': false,
        'durationSeconds': null,
      };
  final courses = [
    course(
      'd1',
      'Flutter Foundations',
      'Development',
      'Nadia Ahmed',
      'Build confidence with widgets, layout, and state. Study the essentials in short, practical sessions.',
      4,
    ),
    course(
      'd2',
      'Design for Everyone',
      'UI / UX',
      'Imran Khan',
      'Discover accessible interfaces, design systems, and typography.',
      3,
    ),
    course(
      'd3',
      'Everyday Data Skills',
      'Programming',
      'Maya Rahman',
      'Make sense of data, from tables to clear visual stories.',
      3,
    ),
    course(
      'd4',
      'Study Smarter',
      'Study skills',
      'LearnRelay team',
      'Create an achievable study routine and stay focused, even on busy days.',
      3,
    ),
  ];
  final lessons = [
    lesson(
      'l1',
      'd1',
      'Build your first widget',
      'Widgets are the building blocks of Flutter interfaces.\n\nA widget describes what should be displayed on the screen. Instead of changing views directly, you build a new description whenever the state changes.\n\nTry it\nCreate a Text widget with a welcome message, wrap it in a Padding widget, then place it inside a Column.\n\nReflection\nHow does a widget tree help you organize an interface?',
      1,
    ),
    lesson(
      'l2',
      'd1',
      'Layout with Row & Column',
      'A responsive layout adapts to the space available.\n\nRow arranges children horizontally. Column arranges children vertically. Expanded distributes the available remaining space across the children.\n\nExample\nA course card can use a Row with an icon, an Expanded column of text, and a trailing button.\n\nTry it\nCreate a Column with a title and a Row with two Expanded buttons. Change the screen width and observe the result.\n\nRemember\nUse flexible layouts rather than fixed widths whenever possible.',
      2,
    ),
    lesson(
      'l3',
      'd1',
      'State and interaction',
      'State is information that changes during an app session.\n\nA counter, a completed lesson, and a selected tab are all examples of state. Separate the state from visual widgets so it can be tested independently.\n\nTry it\nBuild a small checklist. Update its state when a task is checked. Persist the state before showing a success message.',
      3,
    ),
    lesson(
      'l4',
      'd1',
      'Your first offline feature',
      'Network requests can fail anywhere. Build your application around a local source of truth.\n\nSave progress on the device first. Put operations in an outbox so they can be sent later. Give each operation a unique ID to make retries safe.\n\nReflection\nWhat should the application display if the student completes a lesson while disconnected?',
      4,
    ),
    lesson(
      'l5',
      'd2',
      'Design starts with empathy',
      'Good design starts with understanding the user. Ask what they need, what may be difficult, and how they will recover from a mistake.\n\nCreate clear actions, readable text, and helpful error states.',
      1,
    ),
    lesson(
      'l6',
      'd2',
      'Color and contrast',
      'Use contrast to help readers distinguish foreground and background. Do not rely on color alone to express completion or errors.\n\nTry checking your design in grayscale.',
      2,
    ),
    lesson(
      'l7',
      'd2',
      'Accessible touch targets',
      'Give important buttons enough room for comfortable tapping. Pair icons with labels when their meaning may not be obvious.',
      3,
    ),
    lesson(
      'l8',
      'd3',
      'Understand data tables',
      'A table organizes records as rows and attributes as columns. Identify missing values before drawing conclusions.',
      1,
    ),
    lesson(
      'l9',
      'd3',
      'Create helpful charts',
      'Choose a chart based on the question. Bar charts compare categories and line charts show change over time.',
      2,
    ),
    lesson(
      'l10',
      'd3',
      'Explain the insight',
      'Summarize what the data shows, its limits, and a practical next step.',
      3,
    ),
    lesson(
      'l11',
      'd4',
      'Make a study plan',
      'Plan small achievable sessions. Leave room for breaks and interruptions. Start with your most important task.',
      1,
    ),
    lesson(
      'l12',
      'd4',
      'Practice active recall',
      'Close your notes and try to explain the concept in your own words. Check what you missed, then repeat.',
      2,
    ),
    lesson(
      'l13',
      'd4',
      'Review and reflect',
      'At the end of a session, write down one thing you learned and one question you will revisit.',
      3,
    ),
  ];
  return {
    'records': {
      'course': {for (final c in courses) c['id']: c},
      'lesson': {for (final l in lessons) l['id']: l},
      'enrollment': {
        'e1': {'id': 'e1', 'courseId': 'd1'},
        'e2': {'id': 'e2', 'courseId': 'd2'},
        'e3': {'id': 'e3', 'courseId': 'd3'},
      },
      'progress': {
        'p1': {
          'id': 'p1',
          'lessonId': 'l1',
          'status': 'completed',
          'positionSeconds': 0,
          'clientUpdatedAt': now,
        },
        'p2': {
          'id': 'p2',
          'lessonId': 'l2',
          'status': 'in_progress',
          'positionSeconds': 0,
          'clientUpdatedAt': now,
        },
      },
      'note': {
        'note1': {
          'id': 'note1',
          'lessonId': 'l1',
          'body':
              'Widgets describe the interface. State changes rebuild the relevant UI.',
          'atSeconds': null,
          'createdAt': now,
          'updatedAt': now,
        },
      },
      'bookmark': {},
    },
    'outbox': [],
    'blocked': [],
    'downloads': {
      'l1': {'lessonId': 'l1', 'kind': 'article', 'size': 0, 'mediaId': null},
    },
    'lastLesson': 'l2',
    'cursor': null,
    'lastSync': now,
  };
}

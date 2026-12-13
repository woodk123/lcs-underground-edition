import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcs_new_age/creature/skills.dart';
import 'package:lcs_new_age/engine/console.dart';
import 'package:lcs_new_age/gamestate/game_state.dart' as game;
import 'package:lcs_new_age/gamestate/ledger.dart';
import 'package:lcs_new_age/gamestate/time.dart';
import 'package:lcs_new_age/modern/day_report.dart';
import 'package:lcs_new_age/modern/journal_theme.dart';
import 'package:lcs_new_age/utils/lcsrandom.dart';

import 'support/campaign_fixture.dart';
import 'support/journal_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CampaignFixture fixture;
  late DayHistory history;
  late Console reader;
  setUpAll(() async {
    fixture = await CampaignFixture.load('test/saves/felix_1_0.json');
    await loadJournalFonts();
  });
  setUp(() {
    reader = Console();
    fixture.restoreHeadquarters(console: reader);
    history = DayHistory();
  });

  void advance() {
    game.gameState.date = nextCampaignDay(game.date);
    game.ledger.resetDailyAmounts();
  }

  test('cash and training are copied only between consecutive HQ days', () {
    game.gameState.date = DateTime(2024, 2, 28);
    history.observeHeadquarters();
    expect(history.latest, isNull);
    game.ledger.addFunds(20, Income.pawn);
    history.observeHeadquarters();
    expect(history.latest, isNull);
    advance();
    final person = game.pool.first;
    person.rawSkillXP[Skill.science] = person.skillXP(Skill.science) + 6;
    game.ledger.addFunds(21, Income.donations);
    game.ledger.subtractFunds(7, Expense.groceries);
    addTestCrewMember(name: 'New arrival');
    final snapshot = campaignSnapshot();
    reseedRNG(seed: 175);
    final expected = lcsRandom(100000);
    reseedRNG(seed: 175);
    history.observeHeadquarters();
    final report = history.latest!;
    expect(report.day, '28 Feb');
    expect(report.net, 14);
    expect(report.accounts, [('Donations', 21), ('Groceries', -7)]);
    expect(report.changes, contains('${person.name} · Science +6 XP'));
    expect(report.changes, contains('New arrival · Joined the roster'));
    expect(campaignSnapshot(), snapshot);
    expect(lcsRandom(100000), expected);
    game.ledger.addFunds(50, Income.pawn);
    history.observeHeadquarters();
    expect(history.latest, same(report));
    expect(report.net, 14);
    advance();
    history.observeHeadquarters();
    expect(history.latest!.day, '29 Feb');
    expect(history.latest!.net, 0);
    expect(history.latest!.changes, isEmpty);
  });

  test(
    'never compare across skipped days, reload, rewind or campaign switch',
    () {
      history.observeHeadquarters();
      advance();
      advance();
      history.observeHeadquarters();
      expect(history.latest, isNull);
      advance();
      history.observeHeadquarters();
      expect(history.latest, isNotNull);
      history.reset();
      expect(history.latest, isNull);
      history.observeHeadquarters();
      advance();
      game.gameState.uniqueGameId++;
      history.observeHeadquarters();
      expect(history.latest, isNull);
      advance();
      history.observeHeadquarters();
      expect(history.latest, isNotNull);
      game.gameState.date = game.date.subtract(const Duration(days: 5));
      history.observeHeadquarters();
      expect(history.latest, isNull);
    },
  );

  for (final scale in [1.0, 1.5]) {
    testWidgets('report closes, reopens and links to planning at $scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1024, 720);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      history.observeHeadquarters();
      advance();
      game.ledger.subtractFunds(3, Expense.travel);
      history.observeHeadquarters();
      var plans = 0;
      final snapshot = campaignSnapshot();
      final revision = reader.revision.value;
      Future<void> mount(bool archive) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildJournalTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: DayReportStrip(
                history: history,
                archive: archive,
                onPlan: () => plans++,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await mount(false);
      final open = find.byKey(const ValueKey('open-day-report'));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('Cash change −\$3'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Travel'), findsNothing);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(open, findsNothing);
      await mount(true);
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily plan'));
      await tester.pumpAndSettle();
      expect(plans, 1);
      expect(campaignSnapshot(), snapshot);
      expect(reader.revision.value, revision);
      expect(reader.lastKey, isNull);
      expect(tester.takeException(), isNull);
      advance();
      history.observeHeadquarters();
      await mount(false);
      expect(open, findsOneWidget);
    });
  }
}

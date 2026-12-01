import 'dart:math';

import 'package:flame/game.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mochi_cat_drop/game/components/box_container.dart';
import 'package:mochi_cat_drop/game/components/cat_body.dart';
import 'package:mochi_cat_drop/game/config/cat_tiers.dart';
import 'package:mochi_cat_drop/game/mochi_cat_game.dart';
import 'package:mochi_cat_drop/game/state/game_controller.dart';
import 'package:mochi_cat_drop/services/audio_service.dart';
import 'package:mochi_cat_drop/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeForge2D();
  });

  Future<MochiCatGame> createMountedGame() async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final controller = GameController(storage: storage, random: Random(1));
    controller.startNewGame();
    final audio = AudioService(storage);
    final game = MochiCatGame(
      controller: controller,
      audio: audio,
      preloadSprites: false,
    );
    game.onGameResize(Vector2(400, 650));
    await game.onLoad();
    game.onMount();
    // Flush queued initial world children (walls, visuals)
    game.update(1 / 60);
    game.update(1 / 60);
    return game;
  }

  test('dropped cat never tunnels through a narrow gap between two blocking cats', () async {
    final game = await createMountedGame();

    // Place a tight bottom row of cats spanning wall-to-wall with a narrow 0.56m gap
    // at x = 0 (strictly smaller than Tier 1's 0.88m diameter).
    final r5 = CatTiers.byTier(5).radius; // 1.07
    final r4 = CatTiers.byTier(4).radius; // 0.88
    final blockerY = GamePhysicsConfig.boxBottomY - r5 - 0.01;
    const gap = 0.56;
    final leftX = -(r5 + gap / 2);
    final rightX = r5 + gap / 2;

    final leftBlocker = CatBody(tier: 5, initialPosition: Vector2(leftX, blockerY));
    final rightBlocker = CatBody(tier: 4, initialPosition: Vector2(rightX, GamePhysicsConfig.boxBottomY - r4 - 0.01));
    // Pack outer cats snugly against walls so the bottom row forms a real tight pinch
    final r6 = CatTiers.byTier(6).radius;
    final wedgeLeft = CatBody(tier: 6, initialPosition: Vector2(-3.50, GamePhysicsConfig.boxBottomY - r6 - 0.01));
    final wedgeRight = CatBody(tier: 6, initialPosition: Vector2(3.50, GamePhysicsConfig.boxBottomY - r6 - 0.01));

    await game.world.addAll([leftBlocker, rightBlocker, wedgeLeft, wedgeRight]);
    // Let blockers settle
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }

    // Drop a Tier 1 cat (diameter 0.88m > 0.56m gap) from full drop height right onto the gap!
    final fallingCat = CatBody(
      tier: 1,
      initialPosition: Vector2(0, GamePhysicsConfig.spawnY),
    );
    await game.world.add(fallingCat);

    // Simulate 3 seconds (including an intentional frame spike to test fixed-timestep safety)
    for (var i = 0; i < 180; i++) {
      game.update(i == 25 ? 0.08 : 1 / 60);
    }

    expect(fallingCat.body.isValid, isTrue);
    // Falling cat must rest ABOVE the center line of the blocking cats (never squeezed underneath)
    expect(
      fallingCat.body.position.y,
      lessThan(leftBlocker.body.position.y),
      reason: 'Tier 1 cat should stay supported above the narrow 0.56m gap',
    );

    game.world.physicsWorld.destroy();
  });

  test('dropped cats settle cleanly without endless wiggling/jitter', () async {
    final game = await createMountedGame();

    // Drop 5 distinct non-matching tiers so they stack and settle
    final positions = [
      (1, Vector2(-1.6, 4.5)),
      (2, Vector2(0.0, 4.5)),
      (3, Vector2(1.8, 4.5)),
      (4, Vector2(-0.8, 2.5)),
      (5, Vector2(1.0, 2.2)),
    ];
    final cats = <CatBody>[];
    for (final (tier, pos) in positions) {
      final c = CatBody(tier: tier, initialPosition: pos);
      cats.add(c);
      await game.world.add(c);
    }

    // Simulate 4.5 seconds at 60fps
    for (var i = 0; i < 270; i++) {
      game.update(1 / 60);
    }

    // Every cat should have settled cleanly (near-zero speed or asleep)
    for (final cat in cats) {
      expect(cat.body.isValid, isTrue);
      final speed = cat.body.linearVelocity.length;
      final angSpeed = cat.body.angularVelocity.abs();
      expect(speed, lessThan(0.12), reason: 'Cat tier ${cat.tier} should settle, speed=$speed');
      expect(angSpeed, lessThan(0.25), reason: 'Cat tier ${cat.tier} should stop spinning, ang=$angSpeed');
    }

    game.world.physicsWorld.destroy();
  });

  test('separated same-tier cats do not phantom-merge when dropping another cat on the right edge', () async {
    final game = await createMountedGame();

    final r2 = CatTiers.byTier(2).radius; // 0.57
    final floorY = GamePhysicsConfig.boxBottomY - r2 - 0.01;
    // Two Tier 2 cats separated by a clear 0.35m gap on the left side
    final catA = CatBody(tier: 2, initialPosition: Vector2(-3.2, floorY));
    final catB = CatBody(tier: 2, initialPosition: Vector2(-3.2 + r2 * 2 + 0.35, floorY));
    await game.world.addAll([catA, catB]);

    // Settle for 1 second
    for (var i = 0; i < 60; i++) {
      game.update(1 / 60);
    }
    expect(game.controller.score, 0);

    // Drop a different cat (Tier 3) right against the far right edge of the box
    final r3 = CatTiers.byTier(3).radius;
    final rightEdgeX = GamePhysicsConfig.boxHalfWidth - r3 - 0.08;
    final rightCat = CatBody(
      tier: 3,
      initialPosition: Vector2(rightEdgeX, GamePhysicsConfig.spawnY),
    );
    await game.world.add(rightCat);

    // Simulate 2.5 seconds
    for (var i = 0; i < 150; i++) {
      game.update(1 / 60);
    }

    // Neither Tier 2 cat should have merged!
    expect(game.controller.score, 0);
    expect(catA.isRemoved, isFalse);
    expect(catB.isRemoved, isFalse);
    expect(rightCat.body.position.x, greaterThan(GamePhysicsConfig.boxHalfWidth - r3 * 2.5));

    // Verify walls exist as static body
    expect(game.world.children.whereType<BoxPhysicsWalls>().length, 1);

    game.world.physicsWorld.destroy();
  });

  test('cat dropped off-center onto another cat rolls naturally down into open pocket', () async {
    final game = await createMountedGame();

    final r5 = CatTiers.byTier(5).radius; // 1.07
    final floorY = GamePhysicsConfig.boxBottomY - r5 - 0.01;
    final baseCat = CatBody(tier: 5, initialPosition: Vector2(0, floorY));
    await game.world.add(baseCat);
    for (var i = 0; i < 30; i++) {
      game.update(1 / 60);
    }

    // Drop a Tier 2 cat slightly off-center (x = 0.45) onto the curved right shoulder of Tier 5
    final rollingCat = CatBody(tier: 2, initialPosition: Vector2(0.45, floorY - r5 - 1.2));
    await game.world.add(rollingCat);

    var sawRotation = false;
    for (var i = 0; i < 120; i++) {
      game.update(1 / 60);
      if (rollingCat.body.angularVelocity.abs() > 0.3) {
        sawRotation = true;
      }
    }

    expect(sawRotation, isTrue, reason: 'Cat should visibly spin while rolling down curved cat shoulder');
    expect(
      rollingCat.body.position.x,
      greaterThan(1.0),
      reason: 'Cat should roll off the shoulder into the pocket to the right',
    );
    expect(
      rollingCat.body.position.y,
      greaterThan(floorY - 0.2),
      reason: 'Cat should settle down onto the floor pocket',
    );

    game.world.physicsWorld.destroy();
  });

  testWidgets('chain merges happen step-by-step with visible animations, never all in one instant', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final controller = GameController(storage: storage, random: Random(1));
    controller.startNewGame();
    final audio = AudioService(storage);
    final game = MochiCatGame(
      controller: controller,
      audio: audio,
      preloadSprites: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 400,
          height: 650,
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    final r1 = CatTiers.byTier(1).radius;
    final r2 = CatTiers.byTier(2).radius;
    final y1 = GamePhysicsConfig.boxBottomY - r1 - 0.01;
    final y2 = GamePhysicsConfig.boxBottomY - r2 - 0.01;

    // Stack Tier 1 + Tier 1 vertically at x=0, right beside a waiting Tier 2 so the
    // spawned Tier 2 at midpoint (x=0) immediately contacts the waiting Tier 2!
    final c1b = CatBody(tier: 1, initialPosition: Vector2(0.0, y1));
    final c1a = CatBody(tier: 1, initialPosition: Vector2(0.0, y1 - r1 * 1.95));
    final c2 = CatBody(tier: 2, initialPosition: Vector2(r1 + r2 + 0.01, y2));
    await game.world.addAll([c1a, c1b, c2]);

    Future<void> pumpFrames(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 17));
      }
    }

    // Step 2 frames -> pull animation starts; score is still 0 (not instant!)
    await pumpFrames(2);
    expect(game.controller.score, 0);

    // Advance ~0.25s (15 frames) -> first merge (Tier 1 + 1 -> Tier 2) completes (score = 4),
    // but second merge (Tier 2 + 2 -> Tier 3) has NOT happened yet due to post-merge cooldown!
    await pumpFrames(15);
    expect(game.controller.score, 4);

    // Advance another ~0.85s -> cooldown expires, second merge pulls together and completes into Tier 3!
    await pumpFrames(50);
    expect(game.controller.score, greaterThanOrEqualTo(16)); // 4 + (8 * 1.5 = 12) = 16!
    expect(
      game.world.children.whereType<CatBody>().any((c) => c.tier == 3),
      isTrue,
      reason: 'Chain should step cleanly to Tier 3 after the visible step delay',
    );
  });

  testWidgets('merging two Orange cats triggering Fever NEVER deletes separated Pink cats', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.create();
    final controller = GameController(storage: storage, random: Random(3));
    controller.startNewGame();
    // Pre-charge Fever close to 100% (7 * 0.134 = 93.8%) so the upcoming Orange merge triggers Fever!
    for (var i = 0; i < 7; i++) {
      controller.registerMerge(3);
      controller.tick(2.0);
    }
    expect(controller.isFeverActive, isFalse);

    final audio = AudioService(storage);
    final game = MochiCatGame(
      controller: controller,
      audio: audio,
      preloadSprites: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 400,
          height: 650,
          child: GameWidget(game: game),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    final r3 = CatTiers.byTier(3).radius; // Pink Sakura Tabby
    final r4 = CatTiers.byTier(4).radius; // Orange Tangerine
    final y3 = GamePhysicsConfig.boxBottomY - r3 - 0.01;
    final y4 = GamePhysicsConfig.boxBottomY - r4 - 0.01;

    // Two separated Pink cats (far left & center-left) + two touching Orange cats on the right
    final pinkLeft = CatBody(tier: 3, initialPosition: Vector2(-3.6, y3));
    final pinkMid = CatBody(tier: 3, initialPosition: Vector2(-1.2, y3));
    final orangeBase = CatBody(tier: 4, initialPosition: Vector2(2.6, y4));
    final orangeDrop = CatBody(tier: 4, initialPosition: Vector2(2.6, y4 - r4 * 1.95));
    await game.world.addAll([pinkLeft, pinkMid, orangeBase, orangeDrop]);

    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 17));
    }

    // Orange + Orange merged into Tier 5 Calico AND triggered Fever x2!
    final cats = game.world.children.whereType<CatBody>().where((c) => !c.isRemoved).toList();
    expect(cats.where((c) => c.tier == 5).length, 1);
    expect(controller.isFeverActive, isTrue);

    // CRITICAL: Both separated Pink cats MUST STILL BE ON THE BOARD completely untouched!
    expect(
      cats.where((c) => c.tier == 3).length,
      2,
      reason: 'Separated Pink cats must never disappear when Orange cats merge or Fever triggers',
    );
  });
}

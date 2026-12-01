import 'dart:math';
import 'dart:ui';

/// Definition of a single mochi cat tier in the 11-step evolution chain.
class CatTierData {
  const CatTierData({
    required this.tier,
    required this.nameEn,
    required this.nameTh,
    required this.descriptionTh,
    required this.radius,
    required this.mergeScore,
    required this.dropWeight,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.cheekColor,
  });

  /// 1..11
  final int tier;
  final String nameEn;
  final String nameTh;
  final String descriptionTh;

  /// Physics collision radius in Forge2D world units.
  final double radius;

  /// Base score granted when two cats of (tier - 1) merge to form this tier
  /// (or base score for merging this tier).
  final int mergeScore;

  /// Weighted probability for random drop spawning (0 for merge-only tiers).
  final int dropWeight;

  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color cheekColor;

  String get assetPath =>
      'assets/images/cats/cat_${tier.toString().padLeft(2, '0')}.png';
}

/// Global physics and balance constants for Mochi Cat Drop.
class GamePhysicsConfig {
  GamePhysicsConfig._();

  // Snappy Suika-style gravity without excessive impact speed that causes tunneling.
  static const double gravityY = 17.5;
  static const double maxFallSpeed = 11.8;

  // Box interior world dimensions (Y axis points DOWN in Forge2D).
  static const double boxWidth = 9.6;
  static const double boxHalfWidth = boxWidth / 2; // 4.8
  static const double boxTopY = -4.2;
  static const double boxBottomY = 6.2;
  static const double boxHeight = boxBottomY - boxTopY; // 10.4
  static const double wallThickness = 0.85;

  // Gameplay markers
  static const double dangerLineY = -2.55;
  static const double spawnY = -5.65;

  // Timing
  static const double dropCooldownSeconds = 0.45;
  static const double dangerGraceSeconds = 2.5;
  static const double comboWindowSeconds = 1.8;
  static const double newCatDangerImmunitySeconds = 1.05;

  // Special bonus when two Tier 11 Royal Mochi Kings collide
  static const int maxTierBurstBonus = 5000;

  // Physics material properties tuned for natural Suika-style rolling into pockets
  // while still settling cleanly without endless jitter or tunneling.
  static const double catDensity = 1.2;
  static const double catFriction = 0.24;
  static const double catRestitution = 0.06;
  static const double catRollingResistance = 0.06;
  static const double catLinearDamping = 0.18;
  static const double catAngularDamping = 0.45;
  static const double catSleepThreshold = 0.08;

  // Step-by-step merge pacing so players clearly see each merge & chain reaction.
  static const double mergePullDurationSeconds = 0.14;
  static const double postMergeCooldownSeconds = 0.26;
  static const double mergeDistanceTolerance = 0.025;
}

class CatTiers {
  CatTiers._();

  static const int maxTier = 11;
  static const int maxDroppableTier = 5;

  static const List<CatTierData> all = [
    CatTierData(
      tier: 1,
      nameEn: 'White Bean',
      nameTh: 'ลูกแมวขาวจิ๋ว',
      descriptionTh: 'โมจิถั่วขาวตัวจิ๋ว นุ่มนิ่มเด้งดึ๋ง จุดเริ่มต้นของทุกการรวมร่าง!',
      radius: 0.44,
      mergeScore: 2,
      dropWeight: 30,
      primaryColor: Color(0xFFFFFDF9),
      secondaryColor: Color(0xFFF3EBE1),
      accentColor: Color(0xFFFFC0CB),
      cheekColor: Color(0xFFFF9EB0),
    ),
    CatTierData(
      tier: 2,
      nameEn: 'Gray Mochi',
      nameTh: 'แมวเทาตาปรือ',
      descriptionTh: 'น้องงาดำขี้เซา หลับได้ทุกที่แม้กำลังกลิ้งอยู่ในกล่อง',
      radius: 0.57,
      mergeScore: 4,
      dropWeight: 26,
      primaryColor: Color(0xFF9EA5B1),
      secondaryColor: Color(0xFF7D8593),
      accentColor: Color(0xFFE0E5EC),
      cheekColor: Color(0xFFF299A8),
    ),
    CatTierData(
      tier: 3,
      nameEn: 'Sakura Tabby',
      nameTh: 'แมวลายชมพู',
      descriptionTh: 'แมวโมจิซากุระอารมณ์ดี ขยิบตาให้กำลังใจทุกครั้งที่หย่อน',
      radius: 0.72,
      mergeScore: 8,
      dropWeight: 22,
      primaryColor: Color(0xFFFFC1CE),
      secondaryColor: Color(0xFFF18EA4),
      accentColor: Color(0xFFFFE5EB),
      cheekColor: Color(0xFFFF7D9B),
    ),
    CatTierData(
      tier: 4,
      nameEn: 'Tangerine',
      nameTh: 'แมวส้มอ้วน',
      descriptionTh: 'น้องส้มสายกิน ยิ้มตาหยีเสมอเมื่อเห็นขนมโมจิอยู่ใกล้ๆ',
      radius: 0.88,
      mergeScore: 16,
      dropWeight: 14,
      primaryColor: Color(0xFFFFB25E),
      secondaryColor: Color(0xFFE07D2B),
      accentColor: Color(0xFFFFE2BA),
      cheekColor: Color(0xFFFF8375),
    ),
    CatTierData(
      tier: 5,
      nameEn: 'Calico',
      nameTh: 'แมวสามสี',
      descriptionTh: 'สามสีนำโชคประจำคาเฟ่ ชอบโผล่มาช่วยเชื่อมคอมโบเวลาคับขัน',
      radius: 1.07,
      mergeScore: 32,
      dropWeight: 8,
      primaryColor: Color(0xFFFFFBF4),
      secondaryColor: Color(0xFFF39C4F),
      accentColor: Color(0xFF5D5E66),
      cheekColor: Color(0xFFFF90A3),
    ),
    CatTierData(
      tier: 6,
      nameEn: 'Siamese',
      nameTh: 'แมววิเชียรมาศ',
      descriptionTh: 'แมววิเชียรมาศหน้ากากโกโก้ ช่างสงสัยและส่งเสียงเมี้ยวสุดน่ารัก',
      radius: 1.28,
      mergeScore: 64,
      dropWeight: 0,
      primaryColor: Color(0xFFF7EAD7),
      secondaryColor: Color(0xFF7B5744),
      accentColor: Color(0xFF5D3A29),
      cheekColor: Color(0xFFF593A0),
    ),
    CatTierData(
      tier: 7,
      nameEn: 'Tuxedo',
      nameTh: 'แมวทักซิโด้',
      descriptionTh: 'บาริสต้ามาดเนี้ยบผูกหูกระต่ายแดง พร้อมเสิร์ฟชาเขียวร้อนๆ',
      radius: 1.50,
      mergeScore: 128,
      dropWeight: 0,
      primaryColor: Color(0xFF424651),
      secondaryColor: Color(0xFFFFFBF4),
      accentColor: Color(0xFFE85D68),
      cheekColor: Color(0xFFF58E9D),
    ),
    CatTierData(
      tier: 8,
      nameEn: 'Matcha Cream',
      nameTh: 'แมวมัทฉะ',
      descriptionTh: 'หอมกลิ่นชาเขียวเกียวโต มีใบชาน้อยประดับบนหัวช่วยเติมพลัง Fever',
      radius: 1.74,
      mergeScore: 256,
      dropWeight: 0,
      primaryColor: Color(0xFFB5DCA0),
      secondaryColor: Color(0xFF7BB364),
      accentColor: Color(0xFFF5FFE8),
      cheekColor: Color(0xFFFF9AA8),
    ),
    CatTierData(
      tier: 9,
      nameEn: 'Ragdoll Fluff',
      nameTh: 'แมวขนฟูแร็กดอลล์',
      descriptionTh: 'ก้อนเมฆขนปุยนุ่มฟูที่สุดในร้าน กลิ้งไปทางไหนทุกคนก็ใจละลาย',
      radius: 2.02,
      mergeScore: 512,
      dropWeight: 0,
      primaryColor: Color(0xFFFDF3E5),
      secondaryColor: Color(0xFF8B6956),
      accentColor: Color(0xFF9AC9EE),
      cheekColor: Color(0xFFFF98AA),
    ),
    CatTierData(
      tier: 10,
      nameEn: 'Golden Taiyaki',
      nameTh: 'แมวทองอุ้มปลา',
      descriptionTh: 'แมวสีทองคำพกขนมไทยากิคู่ใจ แค่ได้รวมถึงก็ใกล้เป็นตำนานแล้ว!',
      radius: 2.32,
      mergeScore: 1024,
      dropWeight: 0,
      primaryColor: Color(0xFFFFD87A),
      secondaryColor: Color(0xFFE59D3C),
      accentColor: Color(0xFFFFF3C4),
      cheekColor: Color(0xFFFF868E),
    ),
    CatTierData(
      tier: 11,
      nameEn: 'Royal Mochi King',
      nameTh: 'ราชันย์แมวมงกุฎ',
      descriptionTh: 'ขั้นสูงสุดแห่งอาณาจักรโมจิ! หากชนกัน 2 ตัวจะระเบิดโบนัส +5,000 แต้ม!',
      radius: 2.66,
      mergeScore: 2048,
      dropWeight: 0,
      primaryColor: Color(0xFFFFE599),
      secondaryColor: Color(0xFFF0B44C),
      accentColor: Color(0xFFFFD54F),
      cheekColor: Color(0xFFFF8599),
    ),
  ];

  static CatTierData byTier(int tier) {
    final clamped = tier.clamp(1, maxTier);
    return all[clamped - 1];
  }

  /// Picks a droppable tier (1..5) using weighted probabilities.
  /// During the very first few drops, restricts max tier slightly for a smooth ramp-up.
  static int randomDroppableTier(Random random, {int dropsSoFar = 10}) {
    final maxAllowed = dropsSoFar < 2
        ? 2
        : (dropsSoFar < 5 ? 3 : (dropsSoFar < 9 ? 4 : maxDroppableTier));
    final pool = all.where((t) => t.tier <= maxAllowed && t.dropWeight > 0).toList();
    final totalWeight = pool.fold<int>(0, (sum, item) => sum + item.dropWeight);
    var roll = random.nextInt(totalWeight);
    for (final item in pool) {
      roll -= item.dropWeight;
      if (roll < 0) {
        return item.tier;
      }
    }
    return 1;
  }
}

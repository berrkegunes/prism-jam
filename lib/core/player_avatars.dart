import 'package:flutter/material.dart';

/// Handcrafted avatar definitions for Prism Jam player profiles & leaderboards.
class PlayerAvatarSpec {
  final int id;
  final String nameTr;
  final String nameEn;
  final String emoji;
  final Color topColor;
  final Color bottomColor;
  final Color rimColor;

  const PlayerAvatarSpec({
    required this.id,
    required this.nameTr,
    required this.nameEn,
    required this.emoji,
    required this.topColor,
    required this.bottomColor,
    required this.rimColor,
  });

  String label(bool isTr) => isTr ? nameTr : nameEn;
}

const List<PlayerAvatarSpec> kPlayerAvatars = [
  PlayerAvatarSpec(
    id: 0,
    nameTr: 'Prizma Şövalyesi',
    nameEn: 'Prism Knight',
    emoji: '💎',
    topColor: Color(0xFF42A5FF),
    bottomColor: Color(0xFF1557C9),
    rimColor: Color(0xFF9EE0FF),
  ),
  PlayerAvatarSpec(
    id: 1,
    nameTr: 'Kıvılcım Tilkisi',
    nameEn: 'Spark Fox',
    emoji: '🦊',
    topColor: Color(0xFFFF8F40),
    bottomColor: Color(0xFFD13B1D),
    rimColor: Color(0xFFFFD699),
  ),
  PlayerAvatarSpec(
    id: 2,
    nameTr: 'Kozmik Kaşif',
    nameEn: 'Cosmic Explorer',
    emoji: '🚀',
    topColor: Color(0xFFB366FF),
    bottomColor: Color(0xFF4B1CA6),
    rimColor: Color(0xFFE3B8FF),
  ),
  PlayerAvatarSpec(
    id: 3,
    nameTr: 'Buzul Baykuşu',
    nameEn: 'Glacier Owl',
    emoji: '🦉',
    topColor: Color(0xFF4CE5FF),
    bottomColor: Color(0xFF0E6E9E),
    rimColor: Color(0xFFB8F6FF),
  ),
  PlayerAvatarSpec(
    id: 4,
    nameTr: 'Zümrüt Ejder',
    nameEn: 'Emerald Dragon',
    emoji: '🐉',
    topColor: Color(0xFF2CE8A9),
    bottomColor: Color(0xFF077D59),
    rimColor: Color(0xFFA2FCE0),
  ),
  PlayerAvatarSpec(
    id: 5,
    nameTr: 'Altın Taç',
    nameEn: 'Golden Crown',
    emoji: '👑',
    topColor: Color(0xFFFFCF54),
    bottomColor: Color(0xFFC47300),
    rimColor: Color(0xFFFFF0A6),
  ),
  PlayerAvatarSpec(
    id: 6,
    nameTr: 'Sakura Kedisi',
    nameEn: 'Sakura Cat',
    emoji: '🐱',
    topColor: Color(0xFFFF85A8),
    bottomColor: Color(0xFFC72C5E),
    rimColor: Color(0xFFFFC7D8),
  ),
  PlayerAvatarSpec(
    id: 7,
    nameTr: 'Siber Robot',
    nameEn: 'Cyber Bot',
    emoji: '🤖',
    topColor: Color(0xFF00D8F5),
    bottomColor: Color(0xFF2C277A),
    rimColor: Color(0xFF94F4FF),
  ),
  PlayerAvatarSpec(
    id: 8,
    nameTr: 'Okyanus Yunusu',
    nameEn: 'Ocean Dolphin',
    emoji: '🐬',
    topColor: Color(0xFF21C7D9),
    bottomColor: Color(0xFF094B70),
    rimColor: Color(0xFFA1F1FA),
  ),
  PlayerAvatarSpec(
    id: 9,
    nameTr: 'Gölge Ninja',
    nameEn: 'Shadow Ninja',
    emoji: '🥷',
    topColor: Color(0xFF545E7A),
    bottomColor: Color(0xFF191D2B),
    rimColor: Color(0xFFFF5C7C),
  ),
  PlayerAvatarSpec(
    id: 10,
    nameTr: 'Ateş Anka',
    nameEn: 'Fire Phoenix',
    emoji: '🔥',
    topColor: Color(0xFFFF6E30),
    bottomColor: Color(0xFF9E1520),
    rimColor: Color(0xFFFFDF80),
  ),
  PlayerAvatarSpec(
    id: 11,
    nameTr: 'Prizma Büyücüsü',
    nameEn: 'Prism Wizard',
    emoji: '🧙',
    topColor: Color(0xFFD65CFF),
    bottomColor: Color(0xFF6B149E),
    rimColor: Color(0xFFF3BAFF),
  ),
];

PlayerAvatarSpec avatarSpecForId(int id) =>
    kPlayerAvatars[id.clamp(0, kPlayerAvatars.length - 1)];

/// Tactile glossy 3D circular avatar badge used on Home, Podium, Leaderboard & Profile Picker.
class PrismAvatarBadge extends StatelessWidget {
  final int avatarId;
  final double size;
  final Color? overrideBorder;
  final double borderWidth;
  final bool glowing;

  const PrismAvatarBadge({
    super.key,
    required this.avatarId,
    this.size = 42,
    this.overrideBorder,
    this.borderWidth = 2.0,
    this.glowing = false,
  });

  @override
  Widget build(BuildContext context) {
    final spec = avatarSpecForId(avatarId);
    final rim = overrideBorder ?? spec.rimColor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [spec.topColor, spec.bottomColor],
        ),
        border: Border.all(color: rim, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: (glowing ? spec.topColor : Colors.black)
                .withValues(alpha: glowing ? 0.45 : 0.28),
            blurRadius: glowing ? 14 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Top curved specular glass gleam
          Positioned(
            top: size * 0.08,
            left: size * 0.18,
            right: size * 0.18,
            child: Container(
              height: size * 0.24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.36),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Text(
            spec.emoji,
            style: TextStyle(fontSize: size * 0.52, height: 1.0),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../core/player_avatars.dart';
import '../core/prism_colors.dart';
import '../core/progress_store.dart';
import '../core/sound_service.dart';
import 'tactile_widgets.dart';

/// Interactive Player Profile Sheet allowing players to set their custom display
/// name and pick from 12 handcrafted Prism Jam avatars.
class ProfileEditSheet extends StatefulWidget {
  const ProfileEditSheet({super.key});

  @override
  State<ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends State<ProfileEditSheet> {
  late final TextEditingController _nameController;
  late int _selectedAvatarId;

  @override
  void initState() {
    super.initState();
    final store = ProgressStore.instance;
    _nameController = TextEditingController(text: store.playerName);
    _selectedAvatarId = store.avatarId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    SoundService.instance.playWin();
    ProgressStore.instance.updateProfile(
      displayName: _nameController.text,
      newAvatarId: _selectedAvatarId,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    final theme = store.theme;
    final s = store.s;
    final selectedSpec = avatarSpecForId(_selectedAvatarId);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surfaceCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: theme.surfaceBorder, width: 1.5),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.textSecondary.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.isTr ? 'Oyuncu Profili' : 'Player Profile',
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.isTr
                    ? 'İsmini ve avatarını seç — Günlük Lig\'de böyle görünürsün!'
                    : 'Choose your name & avatar — shown in the Daily League!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),

              // Live Avatar Preview + Name Preview
              PrismAvatarBadge(
                avatarId: _selectedAvatarId,
                size: 78,
                borderWidth: 3.0,
                glowing: true,
              ),
              const SizedBox(height: 8),
              Text(
                selectedSpec.label(s.isTr),
                style: TextStyle(
                  color: selectedSpec.rimColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),

              // Display Name Input
              TextField(
                controller: _nameController,
                maxLength: 16,
                textInputAction: TextInputAction.done,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  counterStyle: TextStyle(
                    color: theme.textSecondary,
                    fontSize: 11,
                  ),
                  hintText: s.isTr
                      ? 'Oyuncu adını yaz (örn: Berke)'
                      : 'Enter player name (e.g. Alex)',
                  hintStyle: TextStyle(
                    color: theme.textSecondary.withValues(alpha: 0.65),
                    fontWeight: FontWeight.w600,
                  ),
                  prefixIcon: Icon(Icons.person_rounded, color: theme.accent),
                  filled: true,
                  fillColor: theme.gridCell,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: theme.surfaceBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: theme.surfaceBorder, width: 1.4),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: theme.accent, width: 2.0),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 12 Handcrafted Avatars Grid
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  s.isTr ? 'Avatar Seç' : 'Choose Avatar',
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kPlayerAvatars.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (_, idx) {
                  final av = kPlayerAvatars[idx];
                  final isSel = idx == _selectedAvatarId;
                  return GestureDetector(
                    onTap: () {
                      SoundService.instance.playUiTap();
                      setState(() => _selectedAvatarId = idx);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        color: isSel
                            ? av.topColor.withValues(alpha: 0.22)
                            : theme.gridCell,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSel ? av.rimColor : theme.surfaceBorder,
                          width: isSel ? 2.4 : 1.2,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PrismAvatarBadge(
                            avatarId: av.id,
                            size: 48,
                            borderWidth: isSel ? 2.4 : 1.6,
                            glowing: isSel,
                          ),
                          if (isSel)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10C98F),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),

              TactileButton.prism(
                color: PrismColor.emerald,
                width: double.infinity,
                borderRadius: 18,
                lipHeight: 5.0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                onTap: _save,
                child: Text(
                  s.isTr ? 'Profili Kaydet' : 'Save Profile',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

part of 'profile_screen.dart';

// ---------------------------------------------------------------------------
// Profile picture
// ---------------------------------------------------------------------------

class _PhotoButton extends StatefulWidget {
  final AppState state;
  const _PhotoButton({required this.state});

  @override
  State<_PhotoButton> createState() => _PhotoButtonState();
}

class _PhotoButtonState extends State<_PhotoButton> {
  bool _busy = false;

  Future<void> _change() async {
    final state = widget.state;
    final hasPhoto = state.user?.avatarId != null;
    String? choice = 'pick';
    if (hasPhoto) {
      choice = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: AppColors.paper,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_outlined),
                title: const Text('Choose a new photo'),
                onTap: () => Navigator.pop(ctx, 'pick'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.brick),
                title: Text('Remove photo', style: AppText.sans(size: 16, color: AppColors.brick)),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    }
    if (choice == null || !mounted) return;
    try {
      if (choice == 'remove') {
        setState(() => _busy = true);
        await state.removeAvatar();
        if (mounted) showToast(context, 'Profile picture removed.');
      } else {
        final picked = await pickImage(context, maxSide: 400);
        if (picked == null || !mounted) return;
        setState(() => _busy = true);
        await state.uploadAvatar(picked.$1, picked.$2);
        if (mounted) showToast(context, 'Profile picture updated.');
      }
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final user = widget.state.user;
        if (user == null) return const SizedBox(width: 82, height: 82);
        return Semantics(
          button: true,
          label: 'Change profile picture',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _busy ? null : _change,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Avatar(name: user.name, size: 82, ring: const Color(0xFFB8955F), imageId: user.avatarId),
                  if (_busy)
                    const Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.all(22),
                        child: CircularProgressIndicator(color: AppColors.ochre, strokeWidth: 3),
                      ),
                    ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: AppColors.ochre,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.walnut, width: 2.5),
                      ),
                      child: const Icon(Icons.photo_camera_rounded, size: 15, color: AppColors.walnut),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Edit profile
// ---------------------------------------------------------------------------

Future<void> showEditProfile(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ResponsiveCenter(maxWidth: 600, child: _EditProfileSheet()),
    );

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet();

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final state = AppState.instance;
  late final _name = TextEditingController(text: state.user!.name);
  late final _phone = TextEditingController(text: state.user!.phone);
  late String _year = state.user!.year;
  final Map<String, String> _errors = {};
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _errors.clear();
      _busy = true;
    });
    try {
      await state.updateProfile(name: _name.text.trim(), year: _year, phone: _phone.text.trim());
      if (!mounted) return;
      Navigator.pop(context);
      showToast(context, 'Profile saved.');
    } on AppException catch (e) {
      setState(() => _errors[e.field ?? 'name'] = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 22, 26, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Edit profile', style: AppText.serif(size: 26, weight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(state.user!.email, style: AppText.hint()),
                          Text('Tap the photo to change it.', style: AppText.hint()),
                        ],
                      ),
                    ),
                    _PhotoButton(state: state),
                  ],
                ),
                const SizedBox(height: 18),
                LabeledField(label: 'Full name', controller: _name, error: _errors['name']),
                const FieldLabel('Year of study'),
                DropdownButtonFormField<String>(
                  initialValue: yearsOfStudy.contains(_year) ? _year : null,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.ink),
                  style: AppText.sans(size: 17),
                  dropdownColor: AppColors.field,
                  borderRadius: BorderRadius.circular(16),
                  decoration: fieldDecoration(error: _errors['year'] != null),
                  items: yearsOfStudy.map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                  onChanged: (v) => setState(() => _year = v ?? _year),
                ),
                const SizedBox(height: 14),
                LabeledField(
                  label: 'Phone',
                  optional: true,
                  hint: '22 456 789',
                  controller: _phone,
                  keyboard: TextInputType.phone,
                  helper: 'Shown only to students whose request you accept.',
                  error: _errors['phone'],
                ),
                const SizedBox(height: 8),
                PrimaryButton(label: _busy ? 'Saving…' : 'Save changes', onPressed: _busy ? null : _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

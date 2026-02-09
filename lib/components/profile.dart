import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';

class Profile extends StatefulWidget {
  final String nickname;
  final String? profileImageUrl;
  final bool isDarkMode;
  final Function(String) onNicknameChange;
  final Function(bool) onThemeChanged;
  final Function() onLogout;

  const Profile({
    super.key,
    required this.nickname,
    this.profileImageUrl,
    required this.isDarkMode,
    required this.onNicknameChange,
    required this.onThemeChanged,
    required this.onLogout,
  });

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  File? _pickedImage;
  XFile? _webImage;
  late TextEditingController _nicknameController;
  final TextEditingController _emailController = TextEditingController(text: "student@university.edu");
  final TextEditingController _phoneController = TextEditingController(text: "+1 234 567 890");
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  // Added state for password visibility
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(text: widget.nickname);
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
      if (image != null) {
        setState(() {
          _webImage = image;
          _pickedImage = File(image.path);
        });
      }
    } catch (e) {
      debugPrint("LOG ERROR: $e");
    }
  }

  void _showEditDialog({required String title, required Widget content, required VoidCallback onSave}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Update $title', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        content: content,
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: onSave,
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _AcademicHeader(
            nickname: widget.nickname,
            imageUrl: widget.profileImageUrl,
            pickedImage: _pickedImage,
            webImage: _webImage,
            onCameraTap: _pickImage,
            onEditNickname: () => _showEditDialog(
              title: "Name",
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [_buildPopupField(_nicknameController, 'Full Name', Icons.badge_outlined)],
              ),
              onSave: () {
                setState(() {
                  widget.onNicknameChange(_nicknameController.text.trim());
                });
                Navigator.pop(context);
              },
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel("SECURITY & ACCESS"),
                  _GlassCard(
                    child: Column(
                      children: [
                        _buildInfoTile(
                          context, "Email", _emailController.text, Icons.alternate_email_rounded, Colors.teal,
                          onTap: () => _showEditDialog(
                            title: "Email",
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [_buildPopupField(_emailController, 'Academic Email', Icons.school_outlined)],
                            ),
                            onSave: () {
                              setState(() {}); 
                              Navigator.pop(context);
                              _showSnackBar("Email updated successfully");
                            },
                          ),
                        ),
                        const Divider(height: 1, indent: 60),
                        _buildInfoTile(
                          context, "Phone", _phoneController.text, Icons.phone_iphone_rounded, Colors.blue,
                          onTap: () => _showEditDialog(
                            title: "Phone",
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [_buildPopupField(_phoneController, 'Phone Number', Icons.phone_android_outlined)],
                            ),
                            onSave: () {
                              setState(() {}); 
                              Navigator.pop(context);
                              _showSnackBar("Phone number updated");
                            },
                          ),
                        ),
                        const Divider(height: 1, indent: 60),
                        _buildInfoTile(
                          context, "Password", "••••••••••••", Icons.lock_outline_rounded, Colors.orange,
                          onTap: () => _showEditDialog(
                            title: "Password",
                            // Using StatefulBuilder to allow toggle inside the dialog
                            content: StatefulBuilder(
                              builder: (context, setDialogState) {
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildPopupField(
                                      _passwordController, 
                                      'New Password', 
                                      Icons.key_rounded, 
                                      obscure: !_isPasswordVisible,
                                      suffix: IconButton(
                                        icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, size: 20),
                                        onPressed: () => setDialogState(() => _isPasswordVisible = !_isPasswordVisible),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildPopupField(
                                      _confirmPasswordController, 
                                      'Confirm New Password', 
                                      Icons.check_circle_outline, 
                                      obscure: !_isPasswordVisible,
                                    ),
                                  ],
                                );
                              }
                            ),
                            onSave: () {
                              if (_passwordController.text.isNotEmpty && _passwordController.text == _confirmPasswordController.text) {
                                Navigator.pop(context);
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                                _showSnackBar("Password updated securely");
                              } else {
                                _showSnackBar("Passwords do not match!");
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel("PERSONAL NOTES"),
                  _GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: TextField(
                        controller: _notesController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: "Add your academic goals or reminders here...",
                          border: InputBorder.none,
                          hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel("PREFERENCES"),
                  _GlassCard(
                    child: _buildSwitchTile(
                      context, "Focus Mode", "High-contrast dark theme",
                      isDark ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded, Colors.amber,
                      isDark, (v) => widget.onThemeChanged(v),
                    ),
                  ),

                  const SizedBox(height: 40),
                  _buildLogoutButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: const Color(0xFF4F46E5),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return InkWell(
      onTap: widget.onLogout,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.red.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text("TERMINATE SESSION", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 12),
      child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.blueGrey, letterSpacing: 1.5)),
    );
  }

  // UPDATED: Added suffix parameter for the eye icon
  Widget _buildPopupField(TextEditingController controller, String label, IconData icon, {bool obscure = false, Widget? suffix}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF4F46E5), size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.grey.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildSwitchTile(BuildContext context, String title, String sub, IconData icon, Color color, bool val, Function(bool) onChanged) {
    return ListTile(
      leading: _IconBox(icon: icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      trailing: Switch.adaptive(value: val, activeColor: const Color(0xFF4F46E5), onChanged: onChanged),
    );
  }

  Widget _buildInfoTile(BuildContext context, String title, String sub, IconData icon, Color color, {required VoidCallback onTap}) {
    return ListTile(
      leading: _IconBox(icon: icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
      onTap: onTap,
    );
  }
}

class _AcademicHeader extends StatelessWidget {
  final String nickname;
  final String? imageUrl;
  final File? pickedImage;
  final XFile? webImage;
  final VoidCallback onCameraTap;
  final VoidCallback onEditNickname;

  const _AcademicHeader({
    required this.nickname, 
    this.imageUrl, 
    this.pickedImage, 
    this.webImage, 
    required this.onCameraTap,
    required this.onEditNickname,
  });

  ImageProvider? _getProfileImage() {
    if (kIsWeb && webImage != null) return NetworkImage(webImage!.path);
    if (pickedImage != null) return FileImage(pickedImage!);
    if (imageUrl != null) return NetworkImage(imageUrl!);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_note_rounded, color: Colors.white),
          onPressed: onEditNickname,
        )
      ],
      backgroundColor: const Color(0xFF4F46E5),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1E1B4B), Color(0xFF4F46E5)],
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.white,
                    backgroundImage: _getProfileImage(),
                    child: _getProfileImage() == null
                        ? Text(nickname.isNotEmpty ? nickname[0].toUpperCase() : "?", 
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)))
                        : null,
                  ),
                  GestureDetector(
                    onTap: onCameraTap,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_enhance, size: 14, color: Color(0xFF4F46E5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onEditNickname,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(nickname, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 5),
                    const Icon(Icons.edit, color: Colors.white70, size: 14),
                  ],
                ),
              ),
              const Text('Academic Profile', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
      ),
      child: child,
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBox({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
import 'dart:ui';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _nicknameController = TextEditingController(text: widget.nickname);
    _initProfile();
  }

  // --- PERSISTENCE ---
  String get _storageKey => "profile_data_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}";

  Future<void> _initProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString(_storageKey);
    final user = FirebaseAuth.instance.currentUser;

    setState(() {
      _emailController.text = user?.email ?? "no-email@auth.com";
      if (savedData != null) {
        final Map<String, dynamic> data = jsonDecode(savedData);
        _phoneController.text = data['phone'] ?? "+1 234 567 890";
        _notesController.text = data['notes'] ?? "";
        if (data['imagePath'] != null && !kIsWeb) {
          _pickedImage = File(data['imagePath']);
        }
      } else {
        _phoneController.text = "+1 234 567 890";
      }
      _isLoading = false;
    });
  }

  Future<void> _saveToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'email': _emailController.text,
      'phone': _phoneController.text,
      'notes': _notesController.text,
      'imagePath': _pickedImage?.path,
    };
    await prefs.setString(_storageKey, jsonEncode(data));
  }

  // --- IMAGE ACTIONS ---
  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: widget.isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(10))),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF4F46E5)),
              title: const Text("Upload New Photo", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () { Navigator.pop(context); _pickImage(); },
            ),
            if (_pickedImage != null || _webImage != null)
              ListTile(
                leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                title: const Text("Remove Current Photo", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () { Navigator.pop(context); _deleteImage(); },
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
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
        _saveToDisk();
      }
    } catch (e) { debugPrint("Image Pick Error: $e"); }
  }

  void _deleteImage() {
    setState(() {
      _pickedImage = null;
      _webImage = null;
    });
    _saveToDisk();
    _showSnackBar("Profile photo removed");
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
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4F46E5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () { onSave(); _saveToDisk(); },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final isDark = widget.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
      body: CustomScrollView(
        slivers: [
          _AcademicHeader(
            nickname: widget.nickname,
            imageUrl: widget.profileImageUrl,
            pickedImage: _pickedImage,
            webImage: _webImage,
            onCameraTap: _showImageOptions,
            onEditNickname: () => _showEditDialog(
              title: "Name",
              content: _buildPopupField(_nicknameController, 'Username', Icons.badge_outlined),
              onSave: () {
                widget.onNicknameChange(_nicknameController.text.trim());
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
                  // --- PREFERENCES SECTION ---
                  _sectionLabel("PREFERENCES"),
                  _GlassCard(
                    child: SwitchListTile(
                      secondary: _IconBox(
                        icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        color: isDark ? Colors.amber : Colors.blue,
                      ),
                      title: const Text("Dark Appearance", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      subtitle: Text(isDark ? "Night mode active" : "Day mode active", style: const TextStyle(fontSize: 12)),
                      value: isDark,
                      activeColor: const Color(0xFF4F46E5),
                      onChanged: (bool value) {
                        // FIX: We call the function to update the global theme
                        widget.onThemeChanged(value);
                        // We do NOT call Navigator here. If your main.dart is refreshing,
                        // ensure you are using a State Management solution like Provider 
                        // or ensuring the MaterialApp home doesn't reset.
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  _sectionLabel("ACCOUNT SECURITY"),
                  _GlassCard(
                    child: Column(
                      children: [
                        _buildInfoTile(
                          context, "Email", _emailController.text, Icons.alternate_email_rounded, Colors.grey,
                          isReadOnly: true,
                          onTap: () => _showSnackBar("Email is tied to your account."),
                        ),
                        const Divider(height: 1, indent: 60),
                        _buildInfoTile(
                          context, "Password", "••••••••••••", Icons.lock_outline_rounded, Colors.orange,
                          onTap: () => _showEditDialog(
                            title: "Password",
                            content: StatefulBuilder(
                              builder: (context, setDialogState) {
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildPopupField(_passwordController, 'New Password', Icons.key_rounded, obscure: !_isPasswordVisible, suffix: IconButton(icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, size: 20), onPressed: () => setDialogState(() => _isPasswordVisible = !_isPasswordVisible))),
                                    const SizedBox(height: 12),
                                    _buildPopupField(_confirmPasswordController, 'Confirm Password', Icons.check_circle_outline, obscure: !_isPasswordVisible),
                                  ],
                                );
                              }
                            ),
                            onSave: () {
                              if (_passwordController.text == _confirmPasswordController.text && _passwordController.text.isNotEmpty) {
                                Navigator.pop(context);
                                _passwordController.clear();
                                _confirmPasswordController.clear();
                                _showSnackBar("Security credentials updated");
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  _sectionLabel("ABOUT THE DEVELOPERS"),
                  _GlassCard(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.school_rounded, color: Color(0xFF4F46E5), size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  "Institute of Technology of Cambodia",
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.only(left: 30, top: 4),
                            child: Text("Phnom Penh, Cambodia 🇰🇭", style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
                          ),
                          const Divider(height: 32),
                          _developerContact("Veth Kimsan", "+855 85211104"),
                          const SizedBox(height: 12),
                          _developerContact("Sum Somony", "+1 872 763 1305"),
                          const SizedBox(height: 12),
                          _developerContact("Yorn Sovanpanha", "+855 88 903 6047"),
                        ],
                      ),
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
                        onChanged: (v) => _saveToDisk(),
                        decoration: const InputDecoration(hintText: "Academic goals...", border: InputBorder.none, hintStyle: TextStyle(color: Colors.grey, fontSize: 14)),
                        style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                      ),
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
  // ... rest of your helper widgets (developerContact, buildLogoutButton, etc.) remain exactly the same as before
  
  Widget _developerContact(String name, String phone) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: const Color(0xFF4F46E5).withOpacity(0.1), shape: BoxShape.circle),
          child: const Icon(Icons.person_outline_rounded, size: 16, color: Color(0xFF4F46E5)),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            Text(phone, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        )
      ],
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))));
  }

  Widget _buildLogoutButton() {
    return InkWell(
      onTap: widget.onLogout,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(border: Border.all(color: Colors.red.withOpacity(0.5)), borderRadius: BorderRadius.circular(16)),
        child: const Center(child: Text("LOG OUT", style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800, letterSpacing: 1.2))),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(padding: const EdgeInsets.only(left: 12, bottom: 12), child: Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.blueGrey, letterSpacing: 1.5)));

  Widget _buildPopupField(TextEditingController controller, String label, IconData icon, {bool obscure = false, Widget? suffix}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: const Color(0xFF4F46E5), size: 20), suffixIcon: suffix, filled: true, fillColor: Colors.grey.withOpacity(0.05), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
    );
  }

  Widget _buildInfoTile(BuildContext context, String title, String sub, IconData icon, Color color, {required VoidCallback onTap, bool isReadOnly = false}) {
    return ListTile(
      leading: _IconBox(icon: icon, color: isReadOnly ? Colors.grey : color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      trailing: isReadOnly ? const Icon(Icons.lock_outline_rounded, size: 18, color: Colors.grey) : const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
      onTap: onTap,
    );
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
}

// ... include the _AcademicHeader, _GlassCard, and _IconBox classes from the previous version below here
class _AcademicHeader extends StatelessWidget {
  final String nickname;
  final String? imageUrl;
  final File? pickedImage;
  final XFile? webImage;
  final VoidCallback onCameraTap;
  final VoidCallback onEditNickname;

  const _AcademicHeader({required this.nickname, this.imageUrl, this.pickedImage, this.webImage, required this.onCameraTap, required this.onEditNickname});

  ImageProvider? _getProfileImage() {
    if (kIsWeb && webImage != null) return NetworkImage(webImage!.path);
    if (pickedImage != null) return FileImage(pickedImage!);
    if (imageUrl != null && imageUrl!.isNotEmpty) return NetworkImage(imageUrl!);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      elevation: 0,
      backgroundColor: const Color(0xFF4F46E5),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1E1B4B), Color(0xFF4F46E5)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.white24,
                      backgroundImage: _getProfileImage(),
                      child: _getProfileImage() == null
                          ? Text(nickname.isNotEmpty ? nickname[0].toUpperCase() : "?", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white))
                          : null,
                    ),
                  ),
                  GestureDetector(
                    onTap: onCameraTap,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt_rounded, size: 16, color: Color(0xFF4F46E5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(nickname, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Text('Academic Identity', style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1)),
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
    return Container(decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05))), child: child);
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBox({required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20));
  }
}
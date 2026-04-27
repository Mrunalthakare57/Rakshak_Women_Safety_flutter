import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/user_model.dart';
import '../../models/emergency_contact.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  int _currentStep = 0;
  bool _isLoading = false;
  String? _error;

  // Step 1: Basic Info
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  // Step 2: Personal
  final _addressController = TextEditingController();
  String _gender = 'Female';
  DateTime _dob = DateTime(2000, 1, 1);

  // Step 3: Medical
  final _bloodTypeController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _medicalController = TextEditingController();

  // Step 4: Emergency Contact
  final _contactNameController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _contactRelationController = TextEditingController();

  // Step 5: Mode
  String _mode = 'safety';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        title: const Text('Register', style: TextStyle(color: Colors.white)),
        backgroundColor: AppTheme.surfaceDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(
            context,
          ).colorScheme.copyWith(primary: AppTheme.primaryPink),
        ),
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: _onStepContinue,
          onStepCancel: _currentStep > 0
              ? () => setState(() => _currentStep--)
              : null,
          controlsBuilder: (context, details) {
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : details.onStepContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isLoading && _currentStep == 4
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _currentStep == 4 ? 'Create Account' : 'Next',
                              style: const TextStyle(color: Colors.white),
                            ),
                    ),
                  ),
                  if (_currentStep > 0) ...[
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: details.onStepCancel,
                      child: const Text(
                        'Back',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            _buildStep(0, 'Basic Info', _basicInfoFields()),
            _buildStep(1, 'Personal', _personalFields()),
            _buildStep(2, 'Medical', _medicalFields()),
            _buildStep(3, 'Emergency Contact', _contactFields()),
            _buildStep(4, 'Mode', _modeFields()),
          ],
        ),
      ),
    );
  }

  Step _buildStep(int index, String title, Widget content) {
    return Step(
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: content,
      isActive: _currentStep >= index,
      state: _currentStep > index ? StepState.complete : StepState.indexed,
    );
  }

  Widget _basicInfoFields() {
    return Column(
      children: [
        _field(_nameController, 'Full Name', Icons.person),
        _field(
          _emailController,
          'Email',
          Icons.email,
          type: TextInputType.emailAddress,
        ),
        _field(
          _passwordController,
          'Password (min 6 chars)',
          Icons.lock,
          obscure: true,
        ),
        _field(
          _phoneController,
          'Phone',
          Icons.phone,
          type: TextInputType.phone,
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _personalFields() {
    return Column(
      children: [
        _field(_addressController, 'Address', Icons.home),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _gender,
          items: [
            'Female',
            'Male',
            'Other',
          ].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
          onChanged: (v) => setState(() => _gender = v!),
          decoration: _inputDecoration('Gender', Icons.people),
          dropdownColor: AppTheme.surfaceDark,
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.cake, color: AppTheme.primaryPink),
          title: Text(
            'DOB: ${_dob.day}/${_dob.month}/${_dob.year}',
            style: const TextStyle(color: Colors.white),
          ),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _dob,
              firstDate: DateTime(1950),
              lastDate: DateTime.now(),
            );
            if (picked != null) setState(() => _dob = picked);
          },
          tileColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _medicalFields() {
    return Column(
      children: [
        _field(_bloodTypeController, 'Blood Type (optional)', Icons.bloodtype),
        _field(
          _allergiesController,
          'Allergies (optional)',
          Icons.warning_amber,
        ),
        _field(
          _medicalController,
          'Medical Conditions (optional)',
          Icons.medical_information,
        ),
      ],
    );
  }

  Widget _contactFields() {
    return Column(
      children: [
        _field(_contactNameController, 'Contact Name', Icons.person),
        _field(
          _contactPhoneController,
          'Contact Phone',
          Icons.phone,
          type: TextInputType.phone,
        ),
        _field(_contactRelationController, 'Relation', Icons.family_restroom),
      ],
    );
  }

  Widget _modeFields() {
    return Column(
      children: [
        RadioListTile<String>(
          title: const Text(
            '🆘 Safety Mode',
            style: TextStyle(color: Colors.white),
          ),
          subtitle: const Text(
            'Get help when in danger',
            style: TextStyle(color: Colors.grey),
          ),
          value: 'safety',
          groupValue: _mode,
          onChanged: (v) => setState(() => _mode = v!),
          activeColor: AppTheme.primaryPink,
          tileColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        const SizedBox(height: 8),
        RadioListTile<String>(
          title: const Text(
            '🛡️ Helper Mode',
            style: TextStyle(color: Colors.white),
          ),
          subtitle: const Text(
            'Respond to nearby alerts',
            style: TextStyle(color: Colors.grey),
          ),
          value: 'helper',
          groupValue: _mode,
          onChanged: (v) => setState(() => _mode = v!),
          activeColor: AppTheme.primaryPink,
          tileColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType type = TextInputType.text,
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: type,
        obscureText: obscure,
        decoration: _inputDecoration(label, icon),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey),
      prefixIcon: Icon(icon, color: AppTheme.primaryPink),
      filled: true,
      fillColor: AppTheme.surfaceDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  void _onStepContinue() {
    // Validate step 1 (basic info)
    if (_currentStep == 0) {
      if (_nameController.text.trim().isEmpty) {
        setState(() => _error = 'Name is required');
        return;
      }
      if (_emailController.text.trim().isEmpty ||
          !_emailController.text.contains('@')) {
        setState(() => _error = 'Valid email is required');
        return;
      }
      if (_passwordController.text.length < 6) {
        setState(() => _error = 'Password must be at least 6 characters');
        return;
      }
      setState(() => _error = null);
    }

    if (_currentStep < 4) {
      setState(() => _currentStep++);
    } else {
      _createAccount();
    }
  }

  Future<void> _createAccount() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthService>();
      final db = context.read<DatabaseService>();

      // 1. Create Supabase auth account (auto sign-in handled inside)
      final response = await auth.signUpWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final uid = response.user?.id;
      if (uid == null) {
        throw Exception('Registration failed — no user ID returned');
      }

      debugPrint('[Registration] User created with uid: $uid');
      debugPrint(
        '[Registration] Session: ${response.session != null ? "active" : "null"}',
      );

      // 2. Save user profile
      final user = UserModel(
        uid: uid,
        name: _nameController.text.trim(),
        dob: _dob,
        gender: _gender,
        address: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        bloodType: _bloodTypeController.text.isEmpty
            ? null
            : _bloodTypeController.text.trim(),
        allergies: _allergiesController.text.isEmpty
            ? null
            : _allergiesController.text.trim(),
        medicalConditions: _medicalController.text.isEmpty
            ? null
            : _medicalController.text.trim(),
        emergencyContacts: _contactNameController.text.isNotEmpty
            ? [
                EmergencyContact(
                  name: _contactNameController.text.trim(),
                  phone: _contactPhoneController.text.trim(),
                  relation: _contactRelationController.text.trim(),
                ),
              ]
            : [],
        mode: _mode,
        country: 'IN',
      );

      await db.saveUser(user);
      debugPrint('[Registration] User profile saved to database');

      if (mounted) {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    } catch (e) {
      debugPrint('[Registration] Error: $e');
      String errorMsg = e.toString();
      // Make error messages more user-friendly
      if (errorMsg.contains('User already registered')) {
        errorMsg = 'An account with this email already exists. Try logging in.';
      } else if (errorMsg.contains('Password should be')) {
        errorMsg = 'Password must be at least 6 characters.';
      } else if (errorMsg.contains('Invalid email')) {
        errorMsg = 'Please enter a valid email address.';
      } else if (errorMsg.contains('Email not confirmed')) {
        // This shouldn't happen with auto sign-in, but handle it
        errorMsg =
            'Account created! Please check your email to confirm, then log in.';
      }
      setState(() => _error = errorMsg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _bloodTypeController.dispose();
    _allergiesController.dispose();
    _medicalController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();
    _contactRelationController.dispose();
    super.dispose();
  }
}

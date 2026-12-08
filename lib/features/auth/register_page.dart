import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/app/validators.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/core/services/philippine_location_service.dart';
import 'package:aquera/features/auth/auth_provider.dart';

class RegisterPage extends StatefulWidget {
  final PhilippineLocationGateway? locationGateway;

  const RegisterPage({super.key, this.locationGateway});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const _country = 'Philippines';

  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _street = TextEditingController();
  final _zipCode = TextEditingController();

  late final PhilippineLocationGateway _locations;
  PhilippineLocation? _province;
  PhilippineLocation? _city;
  PhilippineLocation? _barangay;
  List<PhilippineLocation> _provinces = [];
  List<PhilippineLocation> _cities = [];
  List<PhilippineLocation> _barangays = [];
  bool _loadingProvinces = true;
  bool _loadingCities = false;
  bool _loadingBarangays = false;
  String? _provinceError;
  String? _cityError;
  String? _barangayError;
  bool _submitting = false;
  bool _confirmingSubmission = false;
  bool _submittedOnce = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _locations = widget.locationGateway ?? PsgcLocationService();
    _loadProvinces();
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _street.dispose();
    _zipCode.dispose();
    _locations.close();
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    setState(() {
      _loadingProvinces = true;
      _provinceError = null;
    });
    try {
      final provinces = await _locations.fetchProvinces();
      if (!mounted) return;
      setState(() {
        _provinces = provinces;
        _loadingProvinces = false;
      });
    } on LocationDataException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingProvinces = false;
        _provinceError = error.message;
      });
    }
  }

  Future<void> _loadCities(PhilippineLocation province) async {
    setState(() {
      _loadingCities = true;
      _cityError = null;
    });
    try {
      final cities = await _locations.fetchCities(province.code);
      if (!mounted || _province?.code != province.code) return;
      setState(() {
        _cities = cities;
        _loadingCities = false;
      });
    } on LocationDataException catch (error) {
      if (!mounted || _province?.code != province.code) return;
      setState(() {
        _loadingCities = false;
        _cityError = error.message;
      });
    }
  }

  Future<void> _loadBarangays(PhilippineLocation city) async {
    setState(() {
      _loadingBarangays = true;
      _barangayError = null;
    });
    try {
      final barangays = await _locations.fetchBarangays(city.code);
      if (!mounted || _city?.code != city.code) return;
      setState(() {
        _barangays = barangays;
        _loadingBarangays = false;
      });
    } on LocationDataException catch (error) {
      if (!mounted || _city?.code != city.code) return;
      setState(() {
        _loadingBarangays = false;
        _barangayError = error.message;
      });
    }
  }

  void _selectProvince(String? code) {
    final selected = _findLocation(_provinces, code);
    setState(() {
      _province = selected;
      _city = null;
      _barangay = null;
      _cities = [];
      _barangays = [];
      _cityError = null;
      _barangayError = null;
      _loadingCities = false;
      _loadingBarangays = false;
    });
    if (selected != null) _loadCities(selected);
  }

  void _selectCity(String? code) {
    final selected = _findLocation(_cities, code);
    setState(() {
      _city = selected;
      _barangay = null;
      _barangays = [];
      _barangayError = null;
      _loadingBarangays = false;
    });
    if (selected != null) _loadBarangays(selected);
  }

  PhilippineLocation? _findLocation(
    List<PhilippineLocation> locations,
    String? code,
  ) {
    if (code == null) return null;
    for (final location in locations) {
      if (location.code == code) return location;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting || _confirmingSubmission) return;
    if (!_submittedOnce) setState(() => _submittedOnce = true);
    if (!_formKey.currentState!.validate()) return;

    final name = '${_firstName.text.trim()} ${_lastName.text.trim()}';
    if (name.length > 80) {
      await showAppFeedback(
        context,
        title: 'Check your name',
        message: 'First and last name must be 80 characters or fewer.',
        isError: true,
      );
      return;
    }

    setState(() => _confirmingSubmission = true);
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Create account?',
      message: 'Create your AQUÉRA account with the information you entered?',
      confirmLabel: 'Create account',
    );
    if (!mounted) return;
    setState(() => _confirmingSubmission = false);
    if (!confirmed) return;

    setState(() => _submitting = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: name,
      email: _email.text,
      password: _password.text,
      contactNumber: _phone.text,
      address: CustomerAddress(
        houseNumberStreet: _street.text,
        barangay: _barangay?.name ?? '',
        city: _city?.name ?? '',
        province: _province?.name ?? '',
        country: _country,
        zipCode: _zipCode.text,
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!ok) {
      await showAppFeedback(
        context,
        title: 'Could not create account',
        message: auth.error ?? 'Please check your information and try again.',
        isError: true,
      );
      return;
    }
    TextInput.finishAutofillContext();
    if (auth.profileState != AuthProfileState.ready) return;

    Navigator.popUntil(context, (route) => route.isFirst);
  }

  void _goToLogin() {
    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    Widget? suffixIcon,
    String? helperText,
  }) => InputDecoration(
    labelText: label,
    isDense: true,
    prefixIcon: Icon(icon, size: 20),
    suffixIcon: suffixIcon,
    helperText: helperText,
  );

  Widget _textField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    Iterable<String>? autofillHints,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int? maxLength,
    VoidCallback? onSubmitted,
  }) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    autofillHints: autofillHints,
    textCapitalization: textCapitalization,
    obscureText: obscureText,
    maxLength: maxLength,
    onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
    decoration: _decoration(
      label,
      icon,
      suffixIcon: suffixIcon,
    ).copyWith(counterText: maxLength == null ? null : ''),
    validator: validator,
  );

  Widget _locationPicker({
    required Key key,
    required String label,
    required IconData icon,
    required List<PhilippineLocation> locations,
    required PhilippineLocation? selected,
    required bool enabled,
    required bool loading,
    required String hint,
    required String? error,
    required ValueChanged<String?>? onChanged,
    required VoidCallback? onRetry,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DropdownButtonFormField<String>(
        key: key,
        initialValue: selected?.code,
        isExpanded: true,
        decoration: _decoration(
          label,
          icon,
          helperText: loading ? 'Loading locations...' : null,
        ),
        hint: Text(hint, overflow: TextOverflow.ellipsis),
        items: [
          for (final location in locations)
            DropdownMenuItem(
              value: location.code,
              child: Text(location.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: enabled && !loading ? onChanged : null,
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  error,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 440) {
        return Column(children: [first, const SizedBox(height: 12), second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: 12),
          Expanded(child: second),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = _submitting || auth.loading;

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.brandGradientStart,
                      AppColors.brandSecondary,
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(30),
                  ),
                ),
                child: Column(
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.water_drop_rounded,
                          color: Colors.white,
                          size: 40,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'AQUÉRA',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Refill. Book. Relax.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Create Your Account',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Join AQUÉRA for easy water ordering.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        autovalidateMode: _submittedOnce
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppSectionCard(
                              icon: Icons.person_outline,
                              title: 'Personal Information',
                              subtitle: 'Tell us who is creating the account.',
                              children: [
                                _pair(
                                  _textField(
                                    key: const Key('register-first-name'),
                                    controller: _firstName,
                                    label: 'First Name *',
                                    icon: Icons.person_outline,
                                    autofillHints: const [
                                      AutofillHints.givenName,
                                    ],
                                    textCapitalization:
                                        TextCapitalization.words,
                                    validator: (value) => Validators.namePart(
                                      value,
                                      label: 'your first name',
                                    ),
                                  ),
                                  _textField(
                                    key: const Key('register-last-name'),
                                    controller: _lastName,
                                    label: 'Last Name *',
                                    icon: Icons.person_outline,
                                    autofillHints: const [
                                      AutofillHints.familyName,
                                    ],
                                    textCapitalization:
                                        TextCapitalization.words,
                                    validator: (value) => Validators.namePart(
                                      value,
                                      label: 'your last name',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            AppSectionCard(
                              icon: Icons.contact_mail_outlined,
                              title: 'Contact Information',
                              subtitle:
                                  'We use these details for your account.',
                              children: [
                                _textField(
                                  key: const Key('register-email'),
                                  controller: _email,
                                  label: 'Email Address *',
                                  icon: Icons.email_outlined,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  validator: Validators.email,
                                ),
                                _textField(
                                  key: const Key('register-phone'),
                                  controller: _phone,
                                  label: 'Contact Number *',
                                  icon: Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumber,
                                  ],
                                  validator: Validators.philippineMobile,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            AppSectionCard(
                              icon: Icons.location_on_outlined,
                              title: 'Address Information (Optional)',
                              subtitle: 'Add your address now or provide it at delivery checkout.',
                              children: [
                                _textField(
                                  key: const Key('register-house'),
                                  controller: _street,
                                  label: 'House Number / Street',
                                  icon: Icons.home_outlined,
                                  autofillHints: const [
                                    AutofillHints.streetAddressLine1,
                                  ],
                                  textCapitalization: TextCapitalization.words,
                                  maxLength: 120,
                                  validator: (value) => Validators.optionalText(
                                    value,
                                    label: 'Street address',
                                  ),
                                ),
                                _pair(
                                  _locationPicker(
                                    key: const Key('register-barangay'),
                                    label: 'Barangay',
                                    icon: Icons.location_city_outlined,
                                    locations: _barangays,
                                    selected: _barangay,
                                    enabled: _city != null,
                                    loading: _loadingBarangays,
                                    hint: _city == null
                                        ? 'Select city first'
                                        : 'Select barangay',
                                    error: _barangayError,
                                    onChanged: (value) {
                                      setState(() {
                                        _barangay = _findLocation(
                                          _barangays,
                                          value,
                                        );
                                      });
                                    },
                                    onRetry: _city == null
                                        ? null
                                        : () => _loadBarangays(_city!),
                                  ),
                                  _locationPicker(
                                    key: const Key('register-city'),
                                    label: 'City / Municipality',
                                    icon: Icons.location_city_outlined,
                                    locations: _cities,
                                    selected: _city,
                                    enabled: _province != null,
                                    loading: _loadingCities,
                                    hint: _province == null
                                        ? 'Select province first'
                                        : 'Select city',
                                    error: _cityError,
                                    onChanged: _selectCity,
                                    onRetry: _province == null
                                        ? null
                                        : () => _loadCities(_province!),
                                  ),
                                ),
                                _pair(
                                  _locationPicker(
                                    key: const Key('register-province'),
                                    label: 'Province',
                                    icon: Icons.map_outlined,
                                    locations: _provinces,
                                    selected: _province,
                                    enabled: true,
                                    loading: _loadingProvinces,
                                    hint: 'Select province',
                                    error: _provinceError,
                                    onChanged: _selectProvince,
                                    onRetry: _loadProvinces,
                                  ),
                                  DropdownButtonFormField<String>(
                                    key: const Key('register-country'),
                                    initialValue: _country,
                                    isExpanded: true,
                                    decoration: _decoration(
                                      'Country',
                                      Icons.public_outlined,
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: _country,
                                        child: Text('Philippines'),
                                      ),
                                    ],
                                    onChanged: null,
                                  ),
                                ),
                                _textField(
                                  key: const Key('register-zip'),
                                  controller: _zipCode,
                                  label: 'ZIP Code (Optional)',
                                  icon: Icons.markunread_mailbox_outlined,
                                  keyboardType: TextInputType.number,
                                  autofillHints: const [
                                    AutofillHints.postalCode,
                                  ],
                                  maxLength: 12,
                                  validator: (value) => Validators.optionalText(
                                    value,
                                    label: 'ZIP code',
                                    max: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            AppSectionCard(
                              icon: Icons.lock_outline,
                              title: 'Account Security',
                              subtitle: 'Choose a password for your account.',
                              children: [
                                _pair(
                                  _textField(
                                    key: const Key('register-password'),
                                    controller: _password,
                                    label: 'Password *',
                                    icon: Icons.lock_outline,
                                    obscureText: _obscurePassword,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    validator: Validators.newPassword,
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () => setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      ),
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                  _textField(
                                    key: const Key('register-confirm-password'),
                                    controller: _confirm,
                                    label: 'Confirm Password *',
                                    icon: Icons.lock_outline,
                                    obscureText: _obscureConfirm,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: busy || _confirmingSubmission
                                        ? null
                                        : _submit,
                                    validator: (value) =>
                                        Validators.confirmPassword(
                                          value,
                                          _password.text,
                                        ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscureConfirm
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () => setState(
                                        () =>
                                            _obscureConfirm = !_obscureConfirm,
                                      ),
                                      icon: Icon(
                                        _obscureConfirm
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 50,
                              child: FilledButton(
                                onPressed: busy || _confirmingSubmission
                                    ? null
                                    : _submit,
                                child: busy
                                    ? const AppButtonSpinner()
                                    : const Text('Create Account'),
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: busy || _confirmingSubmission
                                  ? null
                                  : _goToLogin,
                              child: const Text(
                                'Already have an account?  Sign In',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/customer_navigation_bar.dart';
import 'package:aquera/app/validators.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/features/auth/auth_actions.dart';
import 'package:aquera/features/auth/auth_provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _street;
  late final TextEditingController _barangay;
  late final TextEditingController _city;
  late final TextEditingController _province;
  late final TextEditingController _zipCode;
  late final TextEditingController _landmark;
  late final TextEditingController _instructions;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    _name = TextEditingController(text: profile?.name ?? '');
    _phone = TextEditingController(text: profile?.phone ?? '');
    _street = TextEditingController(
      text: profile?.address.houseNumberStreet ?? '',
    );
    _barangay = TextEditingController(text: profile?.address.barangay ?? '');
    _city = TextEditingController(text: profile?.address.city ?? '');
    _province = TextEditingController(text: profile?.address.province ?? '');
    _zipCode = TextEditingController(text: profile?.address.zipCode ?? '');
    _landmark = TextEditingController(text: profile?.landmark ?? '');
    _instructions = TextEditingController(
      text: profile?.deliveryInstructions ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _barangay.dispose();
    _city.dispose();
    _province.dispose();
    _zipCode.dispose();
    _landmark.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) return;
    final success = await auth.updateProfile(
      name: _name.text,
      phone: _phone.text,
      address: CustomerAddress(
        houseNumberStreet: _street.text,
        barangay: _barangay.text,
        city: _city.text,
        province: _province.text,
        country: profile.address.country,
        zipCode: _zipCode.text,
      ),
      landmark: _landmark.text,
      deliveryInstructions: _instructions.text,
    );
    if (!mounted) return;
    await showAppFeedback(
      context,
      title: success ? 'Profile updated' : 'Could not update profile',
      message: success
          ? 'Your profile details have been saved.'
          : auth.error ?? 'Please check your connection and try again.',
      isError: !success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_outlined),
            onPressed: () => confirmAndSignOut(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Text(
                                profile.name.trim().isEmpty
                                    ? '?'
                                    : profile.name.trim()[0].toUpperCase(),
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Manage your contact and delivery details.',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppSectionCard(
                      icon: Icons.person_outline,
                      title: 'Personal information',
                      subtitle: 'Keep your account contact details current.',
                      children: [
                        TextFormField(
                          controller: _name,
                          maxLength: 80,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            counterText: '',
                          ),
                          validator: Validators.fullName,
                        ),
                        TextFormField(
                          initialValue: profile.email,
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            helperText:
                                'Email is managed by your sign-in method.',
                          ),
                        ),
                        TextFormField(
                          controller: _phone,
                          maxLength: 24,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile number (optional)',
                            hintText: '09XXXXXXXXX',
                            helperText: 'Required for delivery orders.',
                            counterText: '',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? null
                              : Validators.philippineMobile(value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppSectionCard(
                      icon: Icons.location_on_outlined,
                      title: 'Delivery details',
                      subtitle:
                          'Saved details help prefill checkout. Confirm the area and schedule for every delivery.',
                      children: [
                        for (final field in [
                          (_street, 'House number / street'),
                          (_barangay, 'Barangay'),
                          (_city, 'City / municipality'),
                          (_province, 'Province'),
                          (_landmark, 'Landmark'),
                        ])
                          TextFormField(
                            controller: field.$1,
                            maxLength: 120,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: field.$2,
                              counterText: '',
                            ),
                            validator: (value) =>
                                Validators.optionalText(value, label: field.$2),
                          ),
                        TextFormField(
                          initialValue: profile.address.country,
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Country',
                          ),
                        ),
                        TextFormField(
                          key: const Key('profile-zip'),
                          controller: _zipCode,
                          maxLength: 12,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ZIP code (optional)',
                            counterText: '',
                          ),
                          validator: (value) => Validators.optionalText(
                            value,
                            label: 'ZIP code',
                            max: 12,
                          ),
                        ),
                        TextFormField(
                          controller: _instructions,
                          maxLength: 240,
                          minLines: 2,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Delivery instructions (optional)',
                            hintText:
                                'Gate code, building, or other directions',
                          ),
                          validator: (value) => Validators.optionalText(
                            value,
                            label: 'Delivery instructions',
                            max: 240,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: FilledButton(
                        onPressed: auth.loading ? null : _save,
                        child: auth.loading
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppButtonSpinner(),
                                  SizedBox(width: 12),
                                  Text('Saving profile...'),
                                ],
                              )
                            : const Text('Save profile'),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const CustomerNavigationBar(selectedIndex: 4),
    );
  }
}

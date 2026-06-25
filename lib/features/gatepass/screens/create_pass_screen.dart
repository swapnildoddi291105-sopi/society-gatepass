import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_button.dart';

class CreatePassScreen extends StatefulWidget {
  const CreatePassScreen({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const CreatePassScreen(),
    );
  }

  @override
  State<CreatePassScreen> createState() => _CreatePassScreenState();
}

class _CreatePassScreenState extends State<CreatePassScreen> {
  final _formKey = GlobalKey<FormState>();

  final _visitorNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _flatController = TextEditingController();
  final _hostController = TextEditingController();

  String? _selectedPurpose;

  static const _purposes = [
    'Visiting (\u092E\u093F\u0932\u0928\u0947 \u0906\u0928\u093E)',
    'Delivery (\u0921\u093F\u0932\u0940\u0935\u0930\u0940)',
    'Maintenance (\u092E\u0947\u0902\u091F\u0947\u0928\u0947\u0902\u0938)',
    'Cab/Auto (\u0915\u0948\u092C/\u0911\u091F\u094B)',
    'Other (\u0905\u0928\u094D\u092F)',
  ];

  static final _vehicleRegex = RegExp(
    r'^[A-Z]{2}[-\s]?\d{1,2}[-\s]?[A-Z]{1,2}[-\s]?\d{1,4}$',
    caseSensitive: false,
  );

  @override
  void dispose() {
    _visitorNameController.dispose();
    _mobileController.dispose();
    _vehicleController.dispose();
    _flatController.dispose();
    _hostController.dispose();
    super.dispose();
  }

  void _onSubmit() {
    if (_formKey.currentState?.validate() ?? false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gate Pass Created!')),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            border: Border(
              top: BorderSide(color: AppColors.border),
              left: BorderSide(color: AppColors.border),
              right: BorderSide(color: AppColors.border),
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.badge_outlined,
                        color: AppColors.textOnPrimary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'New Gate Pass',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add visitor details below.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _visitorNameController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.person_outline),
                            labelText: 'Visitor Name',
                            hintText: 'e.g. Rahul Sharma',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _mobileController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.phone_outlined),
                            labelText: 'Mobile Number',
                            hintText: 'e.g. 98765 43210',
                            counterText: '',
                            prefix: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                border: Border(
                                  right: BorderSide(color: AppColors.border),
                                ),
                              ),
                              child: const Text(
                                '+91',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            if (v.trim().length != 10) return 'Enter 10 digits';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedPurpose,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.info_outline),
                            labelText: 'Purpose of Visit',
                          ),
                          dropdownColor: AppColors.surface,
                          items: _purposes
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(
                                    p,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => _selectedPurpose = v,
                          validator: (v) => v == null ? 'Select a purpose' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _vehicleController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.directions_car_outlined),
                            labelText: 'Vehicle Number (Optional)',
                            hintText: 'e.g. MH-01-AB-1234',
                          ),
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            if (!_vehicleRegex.hasMatch(v.trim())) {
                              return 'Invalid format (e.g. MH-01-AB-1234)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _flatController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.apartment_outlined),
                            labelText: 'Flat / Unit Number',
                            hintText: 'e.g. A-204, Tower B',
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _hostController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.house_outlined),
                            labelText: 'Host Resident Name',
                            hintText: 'e.g. Mr. Suresh Patil',
                          ),
                          textInputAction: TextInputAction.done,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: GradientButton(
                  label: 'Create Gate Pass',
                  icon: Icons.check_circle_outline,
                  onTap: _onSubmit,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

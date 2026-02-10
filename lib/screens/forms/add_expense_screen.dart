import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';

import '../../models/expense.dart';
import '../../models/project.dart';
import '../../models/budget.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../services/upload_service.dart';
import '../../providers/expense_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/auth_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  final List<Project> projects;
  const AddExpenseScreen({super.key, required this.projects});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  bool _isLoadingBudgets = false;
  late List<Project> _projects;

  final ImagePicker _picker = ImagePicker();
  XFile? _receiptImage;
  double? _gpsLat;
  double? _gpsLng;

  Project? _selectedProject;
  Budget? _selectedBudget;
  List<Budget> _projectBudgets = [];
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  double? _parseAmount(String input) {
    final normalized = input.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  @override
  void initState() {
    super.initState();
    // Use provided projects or load from provider
    _projects = widget.projects.isNotEmpty
        ? widget.projects
        : Provider.of<ProjectProvider>(context, listen: false).projects;
    
    if (_projects.length == 1) {
      _selectedProject = _projects.first;
      _loadBudgetsForProject(_selectedProject!.id!);
    }
  }

  void _loadBudgetsForProject(int projectId) async {
    setState(() {
      _isLoadingBudgets = true;
      _projectBudgets = [];
      _selectedBudget = null;
    });
    try {
      final budgets = await _apiService.getBudgetsForProject(projectId);
      if (!mounted) return;
      setState(() {
        _projectBudgets = budgets;
        _selectedBudget = _projectBudgets.isNotEmpty ? _projectBudgets.first : null;
      });
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() => _isLoadingBudgets = false);
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickReceiptImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (image != null) {
      setState(() {
        _receiptImage = image;
      });
    }
  }

  Future<void> _ensureLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _gpsLat = position.latitude;
      _gpsLng = position.longitude;
    } catch (_) {
      // On ignore l'erreur : la dépense sera simplement sans GPS
    }
  }

  void _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (_selectedBudget == null) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        const SnackBar(content: Text("Veuillez sélectionner un budget.")),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final expenseProvider = context.read<ExpenseProvider>();

    final amount = _parseAmount(_amountController.text);
    if (amount == null || amount <= 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Montant invalide.")),
      );
      return;
    }
    setState(() => _isLoading = true);

    // Tenter de récupérer la position GPS (non bloquant fonctionnellement)
    await _ensureLocation();
    if (!mounted) return;

    String? receiptUrl;
    if (_receiptImage != null) {
      try {
        receiptUrl = await UploadService.uploadImageFile(
          File(_receiptImage!.path),
        );
      } catch (_) {
        // Upload impossible : on passe en mode offline avec le chemin local
        final offlineExpense = Expense(
          amount: amount,
          description: _descController.text,
          projectId: _selectedProject!.id!,
          projectName: _selectedProject!.name,
          budgetCategoryId: _selectedBudget!.id!,
          date: _selectedDate,
          receiptUrl: _receiptImage!.path,
          gpsLat: _gpsLat,
          gpsLng: _gpsLng,
        );
        await SyncService.queueExpense(offlineExpense);
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              "Upload indisponible. Dépense enregistrée hors-ligne.",
            ),
          ),
        );
        return;
      }
    }

    final expense = Expense(
      amount: amount,
      description: _descController.text,
      projectId: _selectedProject!.id!,
      projectName: _selectedProject!.name,
      budgetCategoryId: _selectedBudget!.id!,
      date: _selectedDate,
      receiptUrl: receiptUrl,
      gpsLat: _gpsLat,
      gpsLng: _gpsLng,
    );

    try {
      final success = await _apiService.addExpense(expense);
      if (!mounted) return;

      if (success) {
        final token = await AuthService.getSavedToken();
        if (!mounted) return;
        if (token != null) {
          final projectProvider =
              Provider.of<ProjectProvider>(context, listen: false);
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          final isAdmin =
              (authProvider.user?.role ?? '').toUpperCase() == 'ADMIN';
          final allowedProjectIds = isAdmin
              ? null
              : projectProvider.projects
                  .map((p) => p.id)
                  .whereType<int>()
                  .toSet();
          await expenseProvider.loadExpenses(
            token,
            allowedProjectIds: allowedProjectIds,
          );
        }

        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(content: Text("Dépense ajoutée avec succès !")),
        );
      } else if (mounted) {
        // Échec côté API : on bascule en mode offline
        await SyncService.queueExpense(expense);
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              "Connexion indisponible. Dépense enregistrée hors-ligne.",
            ),
          ),
        );
      }
    } catch (e) {
      // En cas d'erreur (souvent réseau), on stocke offline
      await SyncService.queueExpense(expense);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            "Problème de connexion. Dépense enregistrée hors-ligne.",
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ajouter une dépense"), backgroundColor: const Color(0xFF009639)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              DropdownButtonFormField<Project>(
                key: ValueKey<String>('project-${_selectedProject?.id}'),
                initialValue: _selectedProject,
                hint: const Text('Sélectionner un projet'),
                items: _projects.map((project) {
                  return DropdownMenuItem(value: project, child: Text(project.name));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedProject = value;
                    _selectedBudget = null; // Reset budget selection
                    if (_selectedProject != null) {
                      _loadBudgetsForProject(_selectedProject!.id!);
                    }
                  });
                },
                validator: (value) => value == null ? 'Veuillez sélectionner un projet.' : null,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              if (_isLoadingBudgets)
                const Center(child: CircularProgressIndicator())
              else if (_selectedProject != null)
                DropdownButtonFormField<Budget>(
                  key: ValueKey<String>('budget-${_selectedBudget?.id}'),
                  initialValue: _selectedBudget,
                  hint: const Text('Sélectionner un budget'),
                  items: _projectBudgets.map((budget) {
                    return DropdownMenuItem(value: budget, child: Text(budget.category.toString().split('.').last));
                  }).toList(),
                  onChanged: (value) => setState(() => _selectedBudget = value),
                  validator: (value) => value == null ? 'Veuillez sélectionner un budget.' : null,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: "Montant (CFA)",
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Champ requis';
                  final amount = _parseAmount(v);
                  if (amount == null || amount <= 0) return 'Montant invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(controller: _descController, decoration: const InputDecoration(labelText: "Description", border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Champ requis' : null),
              const SizedBox(height: 16),
              // Photo du reçu
              _ReceiptCard(
                image: _receiptImage,
                onPick: _pickReceiptImage,
                onClear: () => setState(() => _receiptImage = null),
              ),
              const SizedBox(height: 8),
              // Info GPS (simple indication si capturé)
              if (_gpsLat != null && _gpsLng != null)
                _GpsInfo(lat: _gpsLat!, lng: _gpsLng!),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date de la depense'),
                subtitle: Text(_selectedDate.toIso8601String().substring(0, 10)),
                trailing: const Icon(Icons.calendar_today, size: 18),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE30613), padding: const EdgeInsets.symmetric(vertical: 16)),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text("Valider la dépense", style: TextStyle(color: Colors.white, fontSize: 16)),
              )
            ],
          ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  final XFile? image;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _ReceiptCard({
    required this.image,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Photo du reçu',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.camera_alt, size: 18),
                  label: const Text('Prendre'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (image == null)
              const Center(
                child: Text(
                  'Aucune photo sélectionnée',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              )
            else
              SizedBox(
                height: 80,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(image!.path),
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: InkWell(
                        onTap: onClear,
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black54,
                          ),
                          padding: const EdgeInsets.all(2),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GpsInfo extends StatelessWidget {
  final double lat;
  final double lng;

  const _GpsInfo({required this.lat, required this.lng});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Position capturée: ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
      style: const TextStyle(fontSize: 12, color: Colors.grey),
    );
  }
}

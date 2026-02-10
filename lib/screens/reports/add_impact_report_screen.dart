import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';

import '../../models/impact_report.dart';
import '../../models/project.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../services/upload_service.dart';
import '../../providers/report_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/auth_provider.dart';

class AddImpactReportScreen extends StatefulWidget {
  final List<Project> projects;

  const AddImpactReportScreen({super.key, this.projects = const []});

  @override
  State<AddImpactReportScreen> createState() => _AddImpactReportScreenState();
}

class _AddImpactReportScreenState extends State<AddImpactReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _beneficiariesController = TextEditingController();
  final _activitiesController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  late List<Project> _projects;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _photos = [];
  double? _gpsLat;
  double? _gpsLng;

  Project? _selectedProject;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _projects = widget.projects.isNotEmpty
        ? widget.projects
        : Provider.of<ProjectProvider>(context, listen: false).projects;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _beneficiariesController.dispose();
    _activitiesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _addPhoto() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (image != null) {
      setState(() {
        _photos.add(image);
      });
    }
  }

  Future<void> _ensureLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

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
      // Erreur ignorée, rapport sans GPS
    }
  }

  void _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reportProvider = context.read<ReportProvider>();

    await _ensureLocation();
    if (!mounted) return;

    List<String> photoUrls = [];
    if (_photos.isNotEmpty) {
      try {
        for (final photo in _photos) {
          final url = await UploadService.uploadImageFile(File(photo.path));
          photoUrls.add(url);
        }
      } catch (_) {
        final offlineReport = ImpactReport(
          projectId: _selectedProject!.id!,
          projectName: _selectedProject!.name,
          title: _titleController.text,
          description: _descriptionController.text,
          beneficiariesCount: int.parse(_beneficiariesController.text),
          activitiesDone: _activitiesController.text,
          photos: _photos.map((p) => p.path).toList(),
          gpsLat: _gpsLat,
          gpsLng: _gpsLng,
          date: _selectedDate,
        );
        await SyncService.queueImpactReport(offlineReport);
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              "Upload indisponible. Rapport enregistré hors-ligne.",
            ),
          ),
        );
        return;
      }
    }

    final report = ImpactReport(
      projectId: _selectedProject!.id!,
      projectName: _selectedProject!.name,
      title: _titleController.text,
      description: _descriptionController.text,
      beneficiariesCount: int.parse(_beneficiariesController.text),
      activitiesDone: _activitiesController.text,
      photos: photoUrls,
      gpsLat: _gpsLat,
      gpsLng: _gpsLng,
      date: _selectedDate,
    );

    try {
      final success = await _apiService.addImpactReport(report);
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
          await reportProvider.loadReports(
            token,
            allowedProjectIds: allowedProjectIds,
          );
        }

        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(content: Text("Rapport créé avec succès !")),
        );
      } else if (mounted) {
        await SyncService.queueImpactReport(report);
        if (!mounted) return;
        navigator.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              "Connexion indisponible. Rapport enregistré hors-ligne.",
            ),
          ),
        );
      }
    } catch (e) {
      await SyncService.queueImpactReport(report);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            "Problème de connexion. Rapport enregistré hors-ligne.",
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
      appBar: AppBar(
        title: const Text('Créer un Rapport'),
        backgroundColor: const Color(0xFF009639),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Project Selection
              DropdownButtonFormField<Project>(
                key: ValueKey<int?>(_selectedProject?.id),
                initialValue: _selectedProject,
                hint: const Text('Sélectionner un projet'),
                items: _projects
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                .toList(),
                onChanged: (p) => setState(() => _selectedProject = p),
                validator: (v) => v == null ? 'Veuillez sélectionner un projet' : null,
                decoration: const InputDecoration(
                  labelText: 'Projet',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.folder),
                ),
              ),
              const SizedBox(height: 16),
              // Title
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Titre du Rapport',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 16),
              // Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 16),
              // Beneficiaries
              TextFormField(
                controller: _beneficiariesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nombre de Bénéficiaires',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.people),
                ),
                validator: (v) {
                  if (v!.isEmpty) return 'Requis';
                  if (int.tryParse(v) == null) return 'Nombre invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // Activities
              TextFormField(
                controller: _activitiesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Activités Réalisées',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.checklist),
                ),
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 16),
              // Photos
              _PhotosCard(
                photos: _photos,
                onAdd: _addPhoto,
                onRemove: (index) => setState(() => _photos.removeAt(index)),
              ),
              const SizedBox(height: 8),
              if (_gpsLat != null && _gpsLng != null)
                _GpsInfo(lat: _gpsLat!, lng: _gpsLng!),
              const SizedBox(height: 24),
              // Date Picker
              Card(
                child: ListTile(
                  title: const Text('Date du Rapport'),
                  subtitle: Text(_selectedDate.toString().split(' ')[0]),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _selectDate(context),
                ),
              ),
              const SizedBox(height: 24),
              // Submit Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009639),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Créer le Rapport',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotosCard extends StatelessWidget {
  final List<XFile> photos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  const _PhotosCard({
    required this.photos,
    required this.onAdd,
    required this.onRemove,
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
                  'Photos terrain',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_a_photo, size: 18),
                  label: const Text('Ajouter'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (photos.isEmpty)
              const Center(
                child: Text(
                  'Aucune photo ajoutée',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              )
            else
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemBuilder: (context, index) {
                    final photo = photos[index];
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(photo.path),
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: InkWell(
                            onTap: () => onRemove(index),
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
                    );
                  },
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemCount: photos.length,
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

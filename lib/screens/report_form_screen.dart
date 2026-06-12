// lib/screens/report_form_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../models/report_model.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({super.key});

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  // ── State ──────────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  File? _imageFile;
  Position? _currentPosition;
  bool _isFetchingLocation = false;
  bool _isSubmitting = false;

  static const _green = Color(0xFF2D6A4F);

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    // Otomatis ambil lokasi saat layar pertama dibuka
    _fetchLocation();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  // ── Handlers ──────────────────────────────────────────────────────────────

  Future<void> _fetchLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      final pos = await LocationService.getCurrentLocation();
      setState(() => _currentPosition = pos);
    } catch (e) {
      if (mounted) _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  Future<void> _showImageSourceDialog() async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pilih Sumber Foto',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: _green),
              ),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () async {
                Navigator.pop(context);
                await _pickImage(fromCamera: true);
              },
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.photo_library_rounded, color: _green),
              ),
              title: const Text('Pilih dari Galeri'),
              onTap: () async {
                Navigator.pop(context);
                await _pickImage(fromCamera: false);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage({required bool fromCamera}) async {
    try {
      final file = fromCamera
          ? await CameraService.takePicture()
          : await CameraService.pickFromGallery();
      if (file != null) setState(() => _imageFile = file);
    } catch (e) {
      if (mounted) _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _submitReport() async {
    // 1. Validasi form
    if (!_formKey.currentState!.validate()) return;

    // 2. Pastikan lokasi sudah tersedia
    if (_currentPosition == null) {
      _showError('Data lokasi belum tersedia. Tekan ikon refresh untuk mencoba lagi.');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 3. Buat objek laporan
      final report = Report(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        imagePath: _imageFile?.path,
        createdAt: DateFormat('dd MMM yyyy • HH:mm').format(DateTime.now()),
        status: 'tertunda',
      );

      // 4. Simpan ke SQLite
      await DatabaseHelper.instance.insertReport(report);

      // 5. Reset form
      if (mounted) {
        _titleController.clear();
        _descController.clear();
        setState(() => _imageFile = null);
        _showSuccess('Laporan berhasil disimpan!');
      }
    } catch (e) {
      if (mounted) _showError('Gagal menyimpan laporan: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(message),
        ]),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () {},
        ),
        title: const Text(
          'Buat Laporan Baru',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1B4332),
          ),
        ),
        actions: [
          CircleAvatar(
            radius: 16,
            backgroundColor: _green.withOpacity(0.15),
            child: const Icon(Icons.person_rounded, color: _green, size: 18),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionLabel('Unggah Foto Temuan'),
              const SizedBox(height: 8),
              _buildImagePicker(),
              const SizedBox(height: 16),
              _buildLocationCard(),
              const SizedBox(height: 20),
              _sectionLabel('Judul Laporan', required: true),
              const SizedBox(height: 8),
              _buildTitleField(),
              const SizedBox(height: 16),
              _sectionLabel('Deskripsi Kejadian', required: true),
              const SizedBox(height: 8),
              _buildDescField(),
              const SizedBox(height: 32),
              _buildSubmitButton(),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Data akan disimpan secara lokal di perangkat Anda.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label, {bool required = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1B4332),
          ),
        ),
        if (required)
          const Text(' *', style: TextStyle(color: Colors.red, fontSize: 14)),
      ],
    );
  }

  // ── Photo Picker Widget ────────────────────────────────────────────────────

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _showImageSourceDialog,
      child: Container(
        width: double.infinity,
        height: 160,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _imageFile != null ? _green : Colors.grey.shade200,
            width: _imageFile != null ? 1.5 : 1,
          ),
        ),
        child: _imageFile != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(_imageFile!, fit: BoxFit.cover),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => setState(() => _imageFile = null),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _green.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_a_photo_rounded,
                      color: _green,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Ambil Foto atau Pilih Galeri',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: Color(0xFF2D6A4F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Format JPG atau PNG (Maks 10MB)',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                  ),
                ],
              ),
      ),
    );
  }

  // ── Location Card ─────────────────────────────────────────────────────────

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.location_on_rounded, color: _green, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lokasi Saat Ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1B4332),
                  ),
                ),
                const SizedBox(height: 2),
                _isFetchingLocation
                    ? Row(children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _green.withOpacity(0.6),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Mengambil lokasi...',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ])
                    : _currentPosition != null
                        ? Text(
                            LocationService.formatCoordinates(
                              _currentPosition!.latitude,
                              _currentPosition!.longitude,
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          )
                        : Text(
                            'Gagal mendapatkan lokasi',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red.shade400,
                            ),
                          ),
              ],
            ),
          ),
          // Tombol refresh lokasi
          GestureDetector(
            onTap: _isFetchingLocation ? null : _fetchLocation,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.my_location_rounded,
                color: _isFetchingLocation ? Colors.grey : _green,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Form Fields ───────────────────────────────────────────────────────────

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        hintText: 'Contoh: Kerusakan Pipa Air',
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Judul laporan tidak boleh kosong';
        }
        if (value.trim().length < 5) {
          return 'Judul minimal 5 karakter';
        }
        return null;
      },
    );
  }

  Widget _buildDescField() {
    return TextFormField(
      controller: _descController,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        hintText: 'Ceritakan detail temuan Anda di lapangan...',
        alignLabelWithHint: true,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Deskripsi kejadian tidak boleh kosong';
        }
        if (value.trim().length < 10) {
          return 'Deskripsi minimal 10 karakter';
        }
        return null;
      },
    );
  }

  // ── Submit Button ─────────────────────────────────────────────────────────

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isSubmitting ? null : _submitReport,
        icon: _isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.send_rounded, size: 18),
        label: Text(_isSubmitting ? 'Menyimpan...' : 'Kirim Laporan'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _isSubmitting ? Colors.grey.shade400 : _green,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}

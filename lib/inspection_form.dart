import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'services/location_service.dart';
import 'services/camera_service.dart';
import 'services/storage_service.dart';

class InspectionForm extends StatefulWidget {
  @override
  _InspectionFormState createState() => _InspectionFormState();
}

class _InspectionFormState extends State<InspectionForm> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nopolController = TextEditingController();
  final _kmController = TextEditingController();
  final _alamatController = TextEditingController();
  final _alasanController = TextEditingController();
  final _catatanController = TextEditingController();
  
  // Signature
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  // Form State
  String? _kondisiEksterior;
  String? _kondisiMesin;
  bool _bisaDipindah = true;
  
  // Location
  LocationResult? _currentLocation;
  bool _isLoadingLocation = false;
  String? _locationError;

  // Photos
  String? _fotoDepan;
  String? _fotoBelakang;
  String? _fotoKiri;
  String? _fotoKanan;
  String? _fotoSpeedometer;

  // Autosave Timer
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadDraft();
    _getLocation();

    // Listeners for Autosave
    _nopolController.addListener(_onFieldChanged);
    _kmController.addListener(_onFieldChanged);
    _alamatController.addListener(_onFieldChanged);
    _alasanController.addListener(_onFieldChanged);
    _catatanController.addListener(_onFieldChanged);
    _signatureController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(seconds: 1), () {
      _saveDraft();
    });
  }

  Future<void> _loadDraft() async {
    final draft = await StorageService.loadDraft();
    if (draft != null) {
      setState(() {
        _nopolController.text = draft['nopol'] ?? '';
        _kmController.text = draft['km'] ?? '';
        _alamatController.text = draft['alamat'] ?? '';
        _alasanController.text = draft['alasan'] ?? '';
        _catatanController.text = draft['catatan'] ?? '';
        _kondisiEksterior = draft['kondisiEksterior'];
        _kondisiMesin = draft['kondisiMesin'];
        _bisaDipindah = draft['bisaDipindah'] ?? true;
        _fotoDepan = draft['fotoDepan'];
        _fotoBelakang = draft['fotoBelakang'];
        _fotoKiri = draft['fotoKiri'];
        _fotoKanan = draft['fotoKanan'];
        _fotoSpeedometer = draft['fotoSpeedometer'];
      });
    }
  }

  Future<void> _saveDraft() async {
    final data = {
      'nopol': _nopolController.text,
      'km': _kmController.text,
      'alamat': _alamatController.text,
      'alasan': _alasanController.text,
      'catatan': _catatanController.text,
      'kondisiEksterior': _kondisiEksterior,
      'kondisiMesin': _kondisiMesin,
      'bisaDipindah': _bisaDipindah,
      'fotoDepan': _fotoDepan,
      'fotoBelakang': _fotoBelakang,
      'fotoKiri': _fotoKiri,
      'fotoKanan': _fotoKanan,
      'fotoSpeedometer': _fotoSpeedometer,
    };
    await StorageService.saveDraft(data);
  }

  Future<void> _getLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });

    final loc = await LocationService.getCurrentLocation();
    setState(() {
      _isLoadingLocation = false;
      if (loc != null) {
        if (loc.isMocked) {
          _locationError = "PERINGATAN: Fake GPS terdeteksi!";
        } else {
          _currentLocation = loc;
          if (_alamatController.text.isEmpty) {
            _alamatController.text = loc.address;
          }
        }
      } else {
        _locationError = "Gagal mengambil lokasi";
      }
    });
  }

  Future<void> _takePhoto(String type) async {
    if (_currentLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tunggu hingga lokasi didapatkan!')),
      );
      return;
    }

    final path = await CameraService.takeWatermarkedPhoto(
      _currentLocation!.latitude,
      _currentLocation!.longitude,
      _currentLocation!.address,
    );

    if (path != null) {
      setState(() {
        if (type == 'depan') _fotoDepan = path;
        else if (type == 'belakang') _fotoBelakang = path;
        else if (type == 'kiri') _fotoKiri = path;
        else if (type == 'kanan') _fotoKanan = path;
        else if (type == 'speedo') _fotoSpeedometer = path;
      });
      _saveDraft();
    }
  }

  Widget _buildPhotoTile(String title, String type, String? path) {
    return Column(
      children: [
        Text(title),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _takePhoto(type),
          child: Container(
            height: 100,
            width: 100,
            color: Colors.grey[300],
            child: path != null
                ? Image.file(File(path), fit: BoxFit.cover)
                : const Icon(Icons.camera_alt, size: 50),
          ),
        ),
      ],
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_fotoDepan == null || _fotoBelakang == null || _fotoKiri == null || 
        _fotoKanan == null || _fotoSpeedometer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua 5 foto wajib diambil!')),
      );
      return;
    }

    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanda tangan wajib diisi!')),
      );
      return;
    }

    // Convert signature to bytes
    final Uint8List? signatureBytes = await _signatureController.toPngBytes();

    // Siapkan data
    final formData = {
      'nopol': _nopolController.text,
      'km': _kmController.text,
      'alamat': _alamatController.text,
      'alasan': _alasanController.text,
      'catatan': _catatanController.text,
      'kondisiEksterior': _kondisiEksterior,
      'kondisiMesin': _kondisiMesin,
      'bisaDipindah': _bisaDipindah,
      'fotoDepan': _fotoDepan,
      'fotoBelakang': _fotoBelakang,
      'fotoKiri': _fotoKiri,
      'fotoKanan': _fotoKanan,
      'fotoSpeedometer': _fotoSpeedometer,
      'lat': _currentLocation?.latitude,
      'lng': _currentLocation?.longitude,
      'timestamp': DateTime.now().toIso8601String(),
    };

    // Simulasi Cek Internet & Kirim Data
    bool isOnline = false; // Ganti dengan cek koneksi sebenarnya (misal connectivity_plus)
    
    if (isOnline) {
      // API call to submit data
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data berhasil dikirim!')),
      );
    } else {
      await StorageService.addToQueue(formData);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline: Data disimpan di antrean lokal.')),
      );
    }

    await StorageService.clearDraft();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => InspectionForm()),
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nopolController.dispose();
    _kmController.dispose();
    _alamatController.dispose();
    _alasanController.dispose();
    _catatanController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Form Inspeksi Kendaraan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // NOPOL
              TextFormField(
                controller: _nopolController,
                decoration: const InputDecoration(labelText: 'Nomor Polisi (Misal: B 1234 ABC)'),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Wajib diisi';
                  if (!RegExp(r'^[A-Z]{1,2}\s\d{1,4}\s[A-Z]{1,3}$').hasMatch(val)) {
                    return 'Format plat tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // LOKASI
              Text('Lokasi GPS: ${_currentLocation?.latitude ?? '-'}, ${_currentLocation?.longitude ?? '-'}'),
              if (_locationError != null)
                Text(_locationError!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              TextFormField(
                controller: _alamatController,
                decoration: const InputDecoration(labelText: 'Alamat Kendaraan Ditemukan'),
                maxLines: 2,
                validator: (val) => val == null || val.isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              // FOTO
              const Text('Foto Kendaraan (Wajib)'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _buildPhotoTile('Depan', 'depan', _fotoDepan),
                  _buildPhotoTile('Belakang', 'belakang', _fotoBelakang),
                  _buildPhotoTile('Kiri', 'kiri', _fotoKiri),
                  _buildPhotoTile('Kanan', 'kanan', _fotoKanan),
                  _buildPhotoTile('Speedometer', 'speedo', _fotoSpeedometer),
                ],
              ),
              const SizedBox(height: 16),

              // KONDISI
              DropdownButtonFormField<String>(
                value: _kondisiEksterior,
                items: ['Baik', 'Lecet Ringan', 'Rusak', 'Sangat Rusak']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  setState(() => _kondisiEksterior = val);
                  _saveDraft();
                },
                decoration: const InputDecoration(labelText: 'Kondisi Eksterior'),
                validator: (val) => val == null ? 'Wajib dipilih' : null,
              ),
              DropdownButtonFormField<String>(
                value: _kondisiMesin,
                items: ['Hidup Normal', 'Hidup Tidak Normal', 'Mati']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  setState(() => _kondisiMesin = val);
                  _saveDraft();
                },
                decoration: const InputDecoration(labelText: 'Kondisi Mesin'),
                validator: (val) => val == null ? 'Wajib dipilih' : null,
              ),
              const SizedBox(height: 16),

              // KM
              TextFormField(
                controller: _kmController,
                decoration: const InputDecoration(labelText: 'Kilometer Saat Ini'),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Wajib diisi';
                  final num = int.tryParse(val);
                  if (num == null || num <= 0) return 'Harus angka lebih dari 0';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // BISA DIPINDAHKAN
              const Text('Kendaraan Bisa Dipindahkan?'),
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: _bisaDipindah,
                    onChanged: (val) {
                      setState(() => _bisaDipindah = val!);
                      _saveDraft();
                    },
                  ),
                  const Text('Ya'),
                  Radio<bool>(
                    value: false,
                    groupValue: _bisaDipindah,
                    onChanged: (val) {
                      setState(() => _bisaDipindah = val!);
                      _saveDraft();
                    },
                  ),
                  const Text('Tidak'),
                ],
              ),
              if (!_bisaDipindah)
                TextFormField(
                  controller: _alasanController,
                  decoration: const InputDecoration(labelText: 'Alasan Tidak Bisa Dipindahkan'),
                  maxLines: 2,
                  validator: (val) {
                    if (val == null || val.trim().length < 30) {
                      return 'Alasan wajib diisi (minimal 30 karakter)';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 16),

              // CATATAN
              TextFormField(
                controller: _catatanController,
                decoration: const InputDecoration(labelText: 'Catatan Tambahan (Opsional)'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // SIGNATURE
              const Text('Tanda Tangan Debitur'),
              const Text('Pastikan proses ini disaksikan / dilakukan oleh debitur.', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
                child: Signature(
                  controller: _signatureController,
                  height: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              TextButton(
                onPressed: () => _signatureController.clear(),
                child: const Text('Hapus Tanda Tangan'),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  child: const Text('SUBMIT DATA'),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/gabon_locations.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/house_provider.dart';

class AddEditHouseScreen extends ConsumerStatefulWidget {
  final int? houseId;

  const AddEditHouseScreen({super.key, this.houseId});

  @override
  ConsumerState<AddEditHouseScreen> createState() => _AddEditHouseScreenState();
}

class _AddEditHouseScreenState extends ConsumerState<AddEditHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _priceCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _bedroomsCtrl = TextEditingController(text: '1');
  final _bathroomsCtrl = TextEditingController(text: '1');
  final _areaCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _province = 'Estuaire';
  String _city = 'Libreville';
  String _type = 'rent';
  String _propertyKind = 'house';
  String _paymentMode = 'monthly';
  String _paymentCondition = '1 mois de caution';
  bool _isFurnished = false;
  bool _saving = false;
  bool _loadingExisting = false;

  XFile? _coverFile;
  Uint8List? _coverBytes;
  final List<XFile> _galleryFiles = [];
  final List<Uint8List> _galleryBytes = [];

  final _picker = ImagePicker();

  bool get isEditing => widget.houseId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _loadHouse();
    }
  }

  Future<void> _loadHouse() async {
    setState(() => _loadingExisting = true);
    try {
      final house = await ref.read(houseDetailProvider(widget.houseId!).future);
      if (!mounted) return;
      _priceCtrl.text = house.price.round().toString();
      _districtCtrl.text = house.district;
      _bedroomsCtrl.text = house.bedrooms.toString();
      _bathroomsCtrl.text = (house.bathrooms ?? 1).toString();
      _areaCtrl.text = house.area ?? '';
      _descCtrl.text = house.description;
      setState(() {
        if (house.province != null &&
            gabonProvincesAndCities.containsKey(house.province)) {
          _province = house.province!;
        }
        final cities = gabonProvincesAndCities[_province] ?? const <String>[];
        _city = cities.contains(house.city)
            ? house.city
            : (cities.isNotEmpty ? cities.first : house.city);
        _type = house.type;
        if (house.propertyKind != null &&
            propertyKindLabels.containsKey(house.propertyKind)) {
          _propertyKind = house.propertyKind!;
        }
        if (house.paymentMode != null &&
            paymentModeLabels.containsKey(house.paymentMode)) {
          _paymentMode = house.paymentMode!;
        }
        if (house.paymentCondition != null &&
            paymentConditionOptions.contains(house.paymentCondition)) {
          _paymentCondition = house.paymentCondition!;
        }
        _isFurnished = house.isFurnished;
      });
    } finally {
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _districtCtrl.dispose();
    _bedroomsCtrl.dispose();
    _bathroomsCtrl.dispose();
    _areaCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _coverFile = file;
      _coverBytes = bytes;
    });
  }

  Future<void> _pickGallery() async {
    final files = await _picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (files.isEmpty) return;
    final loaded = <Uint8List>[];
    for (final f in files) {
      loaded.add(await f.readAsBytes());
    }
    setState(() {
      _galleryFiles.addAll(files);
      _galleryBytes.addAll(loaded);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final dio = ref.read(apiClientProvider).dio;
      if (isEditing) {
        await dio.put('/houses/${widget.houseId}', data: {
          'description': _descCtrl.text.trim(),
          'price': double.parse(_priceCtrl.text.trim()),
          'province': _province,
          'city': _city,
          'district': _districtCtrl.text.trim(),
          'bedrooms': int.parse(_bedroomsCtrl.text.trim()),
          'bathrooms': int.parse(_bathroomsCtrl.text.trim()),
          'area': _areaCtrl.text.trim().isEmpty ? null : _areaCtrl.text.trim(),
          'type': _type,
          'property_kind': _propertyKind,
          'payment_mode': _paymentMode,
          'payment_condition': _paymentCondition,
          'is_furnished': _isFurnished,
        });
      } else {
        final formData = FormData.fromMap({
          'description': _descCtrl.text.trim(),
          'price': _priceCtrl.text.trim(),
          'province': _province,
          'city': _city,
          'district': _districtCtrl.text.trim(),
          'bedrooms': _bedroomsCtrl.text.trim(),
          'bathrooms': _bathroomsCtrl.text.trim(),
          if (_areaCtrl.text.trim().isNotEmpty) 'area': _areaCtrl.text.trim(),
          'type': _type,
          'property_kind': _propertyKind,
          'payment_mode': _paymentMode,
          'payment_condition': _paymentCondition,
          'is_furnished': _isFurnished ? 1 : 0,
        });

        if (_coverFile != null && _coverBytes != null) {
          formData.files.add(
            MapEntry(
              'cover',
              MultipartFile.fromBytes(
                _coverBytes!,
                filename: _coverFile!.name,
              ),
            ),
          );
        }

        for (var i = 0; i < _galleryFiles.length; i++) {
          formData.files.add(
            MapEntry(
              'gallery[]',
              MultipartFile.fromBytes(
                _galleryBytes[i],
                filename: _galleryFiles[i].name,
              ),
            ),
          );
        }

        await dio.post('/houses', data: formData);
      }

      ref.invalidate(housesProvider);
      ref.invalidate(myHousesProvider);
      if (isEditing) {
        ref.invalidate(houseDetailProvider(widget.houseId!));
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Annonce modifiée avec succès !'
                : 'Annonce publiée ! Elle apparaît en tête de liste.',
          ),
          backgroundColor: MendeneColors.success,
        ),
      );
      context.go('/my-houses');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: MendeneColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cities = gabonProvincesAndCities[_province] ?? const <String>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Modifier l\'annonce' : 'Publier une annonce'),
      ),
      body: _loadingExisting
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _type,
                                decoration: const InputDecoration(
                                  labelText: 'Statut',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'rent',
                                    child: Text('À louer'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'sale',
                                    child: Text('À vendre'),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _type = v ?? 'rent'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _propertyKind,
                                decoration: const InputDecoration(
                                  labelText: 'Type de bien',
                                ),
                                items: propertyKindLabels.entries
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e.key,
                                        child: Text(e.value),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(
                                  () => _propertyKind = v ?? 'house',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _province,
                                decoration: const InputDecoration(
                                  labelText: 'Province',
                                ),
                                items: gabonProvincesAndCities.keys
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p,
                                        child: Text(p),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v == null) return;
                                  final list =
                                      gabonProvincesAndCities[v] ?? const [];
                                  setState(() {
                                    _province = v;
                                    _city = list.isNotEmpty ? list.first : '';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: cities.contains(_city)
                                    ? _city
                                    : (cities.isNotEmpty ? cities.first : null),
                                decoration:
                                    const InputDecoration(labelText: 'Ville'),
                                items: cities
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _city = v ?? _city),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _districtCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Quartier',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Requis' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Prix (FCFA)',
                          ),
                          validator: (v) {
                            if (v == null || double.tryParse(v.trim()) == null) {
                              return 'Prix numérique requis';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _bedroomsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Chambres',
                                ),
                                validator: (v) => int.tryParse(v ?? '') == null
                                    ? 'Nombre de chambres invalide'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _bathroomsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Douches / SDB',
                                ),
                                validator: (v) =>
                                    int.tryParse(v ?? '') == null ? 'Nombre' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _areaCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Surface (m²)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _paymentMode,
                                decoration: const InputDecoration(
                                  labelText: 'Mode de paiement',
                                ),
                                items: paymentModeLabels.entries
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e.key,
                                        child: Text(e.value),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(
                                  () => _paymentMode = v ?? 'monthly',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _paymentCondition,
                                decoration: const InputDecoration(
                                  labelText: 'Conditions de paiement',
                                ),
                                items: paymentConditionOptions
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(
                                  () => _paymentCondition =
                                      v ?? '1 mois de caution',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          title: const Text('Bien meublé'),
                          value: _isFurnished,
                          onChanged: (v) => setState(() => _isFurnished = v),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descCtrl,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Description détaillée',
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Requis' : null,
                        ),
                        if (!isEditing) ...[
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            onPressed: _pickCover,
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: Text(
                              _coverFile == null
                                  ? 'Choisir la photo de couverture'
                                  : 'Couverture : ${_coverFile!.name}',
                            ),
                          ),
                          if (_coverBytes != null) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _coverBytes!,
                                height: 160,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _pickGallery,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(
                              'Ajouter à la galerie (${_galleryFiles.length} sélectionnée(s))',
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: _saving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  isEditing
                                      ? 'Modifier l\'annonce'
                                      : 'Publier l\'annonce',
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

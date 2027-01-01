import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'login_screen.dart';

class HomeItem {
  final String id;
  final String name;
  final String description;
  final String roomId;

  const HomeItem({
    required this.id,
    required this.name,
    this.description = '',
    required this.roomId,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'roomId': roomId,
      };

  factory HomeItem.fromMap(Map<String, dynamic> data, {String? fallbackId}) {
    return HomeItem(
      id: (data['id'] ?? fallbackId ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      roomId: (data['roomId'] ?? 'living').toString(),
    );
  }

  factory HomeItem.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return HomeItem.fromMap(data, fallbackId: doc.id);
  }
}

class RoomSection {
  final String id;
  String title;
  final IconData icon;
  final Color accentColor;

  RoomSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.accentColor,
  });
}

class HomeMapScreen extends StatefulWidget {
  final String? userEmail;

  const HomeMapScreen({
    super.key,
    this.userEmail,
  });

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  static const Color _burgundy = Color(0xFF6A1B2D);
  static const Color _navy = Color(0xFF14284B);
  static const Color _bgSoft = Color(0xFFF6F7FA);

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _homeTitle = 'خانه من';
  String? _selectedRoomId = 'living';
  bool _isLoading = true;
  bool _cloudSynced = false;

  late final List<RoomSection> _rooms;
  List<HomeItem> _items = [];

  StreamSubscription? _metaSub;
  StreamSubscription? _itemsSub;

  String get _uid {
    final rawEmail =
        (widget.userEmail ?? FirebaseAuth.instance.currentUser?.email ?? '')
            .trim()
            .toLowerCase();
    if (rawEmail.isNotEmpty) {
      final safeEmail = rawEmail.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      return 'email_$safeEmail';
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
    return 'guest_default';
  }

  File get _localCacheFile {
    final dir = Directory.systemTemp;
    return File('${dir.path}/kojast_cache_$_uid.json');
  }

  DocumentReference get _homeDoc =>
      FirebaseFirestore.instance.collection('users').doc(_uid);

  CollectionReference get _itemsCol => _homeDoc.collection('items');

  @override
  void initState() {
    super.initState();
    _rooms = [
      RoomSection(
        id: 'living',
        title: 'پذیرایی',
        icon: Icons.weekend_rounded,
        accentColor: _burgundy,
      ),
      RoomSection(
        id: 'bedroom',
        title: 'اتاق خواب‌ها',
        icon: Icons.bed_rounded,
        accentColor: _navy,
      ),
      RoomSection(
        id: 'kitchen',
        title: 'آشپزخانه',
        icon: Icons.kitchen_rounded,
        accentColor: const Color(0xFF8C2D42),
      ),
      RoomSection(
        id: 'custom',
        title: 'بخش دلخواه',
        icon: Icons.grid_view_rounded,
        accentColor: const Color(0xFF233D6B),
      ),
    ];
    _initData();
  }

  Future<void> _initData() async {
    await _loadLocalCache();
    if (mounted) {
      setState(() => _isLoading = false);
    }
    _startCloudSync();
  }

  Future<void> _loadLocalCache() async {
    try {
      final file = _localCacheFile;
      if (!await file.exists()) return;
      final content = await file.readAsString();
      if (content.trim().isEmpty) return;
      final decoded = jsonDecode(content);
      if (decoded is! Map<String, dynamic>) return;

      final cachedHomeTitle = (decoded['homeTitle'] ?? '').toString().trim();
      final rawRooms = decoded['roomTitles'];
      final rawItems = decoded['items'];

      if (!mounted) return;
      setState(() {
        if (cachedHomeTitle.isNotEmpty) {
          _homeTitle = cachedHomeTitle;
        }
        if (rawRooms is Map) {
          for (final room in _rooms) {
            final val = rawRooms[room.id]?.toString().trim() ?? '';
            if (val.isNotEmpty) room.title = val;
          }
        }
        if (rawItems is List) {
          _items = rawItems
              .whereType()
              .map((m) => HomeItem.fromMap(Map<String, dynamic>.from(m)))
              .toList();
        }
      });
    } catch (_) {}
  }

  Future<void> _saveLocalCache() async {
    try {
      final roomTitles = <String, String>{
        for (final room in _rooms) room.id: room.title,
      };
      final payload = {
        'homeTitle': _homeTitle,
        'roomTitles': roomTitles,
        'items': _items.map((e) => e.toMap()).toList(),
      };
      await _localCacheFile.writeAsString(jsonEncode(payload), flush: true);
    } catch (_) {}
  }

  Future<void> _startCloudSync() async {
    try {
      final snap = await _homeDoc.get().timeout(const Duration(seconds: 5));
      if (!snap.exists) {
        await _homeDoc
            .set({
              'homeTitle': _homeTitle,
              'roomTitles': {
                for (final r in _rooms) r.id: r.title,
              },
              'email': widget.userEmail ??
                  FirebaseAuth.instance.currentUser?.email ??
                  'guest',
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 5));
      }

      if (mounted) {
        setState(() => _cloudSynced = true);
      }

      _metaSub = _homeDoc.snapshots().listen((docSnap) {
        if (!mounted || !docSnap.exists) return;
        final raw = docSnap.data();
        final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
        final remoteHomeTitle = (data['homeTitle'] ?? '').toString().trim();
        final rawRooms = data['roomTitles'];
        final roomMap = rawRooms is Map
            ? Map<String, dynamic>.from(rawRooms)
            : <String, dynamic>{};

        setState(() {
          _cloudSynced = true;
          if (remoteHomeTitle.isNotEmpty) {
            _homeTitle = remoteHomeTitle;
          }
          for (final room in _rooms) {
            final customVal = roomMap[room.id]?.toString().trim() ?? '';
            if (customVal.isNotEmpty) {
              room.title = customVal;
            }
          }
        });
        _saveLocalCache();
      });

      _itemsSub = _itemsCol.snapshots().listen((querySnap) {
        if (!mounted) return;
        final cloudItems = querySnap.docs.map((d) => HomeItem.fromDoc(d)).toList();
        if (cloudItems.isNotEmpty || _cloudSynced) {
          setState(() {
            _cloudSynced = true;
            if (cloudItems.isNotEmpty) {
              _items = cloudItems;
            }
          });
          _saveLocalCache();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _cloudSynced = false);
      }
    }
  }

  @override
  void dispose() {
    _metaSub?.cancel();
    _itemsSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String _roomTitleById(String roomId) {
    for (final room in _rooms) {
      if (room.id == roomId) return room.title;
    }
    return 'نامشخص';
  }

  Future<void> _editHomeName() async {
    final controller = TextEditingController(text: _homeTitle);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'ویرایش نام خانه',
            style: TextStyle(fontFamily: 'Calibri', fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'نام خانه',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('لغو'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() => _homeTitle = result);
      await _saveLocalCache();
      try {
        await _homeDoc
            .set({
              'homeTitle': result,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
  }

  Future<void> _editRoomName(RoomSection room) async {
    final controller = TextEditingController(text: room.title);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'ویرایش نام بخش',
            style: TextStyle(fontFamily: 'Calibri', fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'نام جدید بخش',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('لغو'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _burgundy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() => room.title = result);
      await _saveLocalCache();
      try {
        await _homeDoc
            .set({
              'roomTitles': {room.id: result},
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true))
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
  }

  Future<void> _openItemFormDialog({HomeItem? existingItem}) async {
    final nameController = TextEditingController(text: existingItem?.name ?? '');
    final descController =
        TextEditingController(text: existingItem?.description ?? '');
    String chosenRoomId =
        existingItem?.roomId ?? _selectedRoomId ?? _rooms.first.id;
    final bool isEditing = existingItem != null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(
              isEditing ? 'ویرایش وسیله' : 'افزودن وسیله جدید',
              style: const TextStyle(
                fontFamily: 'Calibri',
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'نام وسیله',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'توضیحات (اختیاری)',
                      hintText: 'مثلاً: داخل کشوی پایینی یا جعبه آبی...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: chosenRoomId,
                    decoration: const InputDecoration(
                      labelText: 'محل نگهداری',
                      border: OutlineInputBorder(),
                    ),
                    items: _rooms
                        .map(
                          (r) => DropdownMenuItem<String>(
                            value: r.id,
                            child: Text(r.title),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => chosenRoomId = val);
                      }
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('لغو'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (nameController.text.trim().isNotEmpty) {
                    Navigator.pop(context, true);
                  }
                },
                child: Text(isEditing ? 'ذخیره تغییرات' : 'افزودن'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved != true) return;

    final cleanName = nameController.text.trim();
    final cleanDesc = descController.text.trim();
    final itemId = existingItem?.id ??
        'item_${DateTime.now().microsecondsSinceEpoch}';

    final itemObj = HomeItem(
      id: itemId,
      name: cleanName,
      description: cleanDesc,
      roomId: chosenRoomId,
    );

    setState(() {
      _selectedRoomId = chosenRoomId;
      if (isEditing) {
        final idx = _items.indexWhere((e) => e.id == existingItem.id);
        if (idx != -1) {
          _items[idx] = itemObj;
        } else {
          _items.add(itemObj);
        }
      } else {
        _items.add(itemObj);
      }
    });

    await _saveLocalCache();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing ? 'تغییرات ذخیره شد' : '«$cleanName» ذخیره شد',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      await _itemsCol
          .doc(itemId)
          .set({
            'id': itemId,
            'name': cleanName,
            'description': cleanDesc,
            'roomId': chosenRoomId,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<void> _deleteItem(HomeItem item) async {
    setState(() {
      _items.removeWhere((element) => element.id == item.id);
    });
    await _saveLocalCache();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('«${item.name}» حذف شد'),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    try {
      await _itemsCol
          .doc(item.id)
          .delete()
          .timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  Future<void> _signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showAllItemsSheet() {
    Navigator.pop(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setSheetState) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            builder: (context, scrollController) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'لیست کلیه‌ی وسایل',
                        style: TextStyle(
                          fontFamily: 'Calibri',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _navy,
                        ),
                      ),
                      Text(
                        '${_items.length} وسیله',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Expanded(
                    child: _items.isEmpty
                        ? const Center(child: Text('هیچ وسیله‌ای ثبت نشده است.'))
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: _items.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = _items[index];
                              final subParts = <String>[
                                'محل: ${_roomTitleById(item.roomId)}',
                                if (item.description.isNotEmpty)
                                  item.description,
                              ];
                              return ListTile(
                                leading: const Icon(
                                  Icons.inventory_2_outlined,
                                  color: _burgundy,
                                ),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(subParts.join(' • ')),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: _navy,
                                      ),
                                      tooltip: 'ویرایش وسیله',
                                      onPressed: () async {
                                        Navigator.pop(context);
                                        await _openItemFormDialog(
                                            existingItem: item);
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: _burgundy,
                                      ),
                                      tooltip: 'حذف وسیله',
                                      onPressed: () async {
                                        await _deleteItem(item);
                                        setSheetState(() {});
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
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

  List<HomeItem> get _filteredItems {
    final q = _searchQuery.trim().toLowerCase();
    return _items.where((item) {
      final matchesRoom = q.isNotEmpty ||
          _selectedRoomId == null ||
          item.roomId == _selectedRoomId;
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          _roomTitleById(item.roomId).toLowerCase().contains(q);
      return matchesRoom && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    String activeEmail = widget.userEmail ?? 'حساب مهمان';
    try {
      final currentEmail = FirebaseAuth.instance.currentUser?.email;
      if (currentEmail != null && currentEmail.isNotEmpty) {
        activeEmail = currentEmail;
      }
    } catch (_) {}

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bgSoft,
        appBar: AppBar(
          backgroundColor: _navy,
          foregroundColor: Colors.white,
          title: Row(
            children: [
              Flexible(
                child: Text(
                  _homeTitle,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Calibri',
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.edit_outlined,
                    size: 20, color: Colors.white),
                tooltip: 'ویرایش نام خانه',
                onPressed: _editHomeName,
              ),
            ],
          ),
        ),
        drawer: Drawer(
          backgroundColor: Colors.white,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
                color: _navy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.home_work_rounded,
                        color: Colors.white, size: 36),
                    const SizedBox(height: 10),
                    Text(
                      _homeTitle,
                      style: const TextStyle(
                        fontFamily: 'Calibri',
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeEmail,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _cloudSynced
                          ? 'وضعیت: همگام با فضای ابری'
                          : 'وضعیت: ذخیره محلی (آماده همگام‌سازی)',
                      style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.list_alt_rounded, color: _navy),
                title: const Text(
                  'لیست کلیه وسایل',
                  style: TextStyle(
                      fontFamily: 'Calibri', fontWeight: FontWeight.bold),
                ),
                trailing: Text('${_items.length}'),
                onTap: _showAllItemsSheet,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: _burgundy),
                title: const Text(
                  'خروج از اکانت',
                  style: TextStyle(
                    fontFamily: 'Calibri',
                    fontWeight: FontWeight.bold,
                    color: _burgundy,
                  ),
                ),
                onTap: _signOut,
              ),
              const Spacer(),
              const Divider(height: 1),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'mahdis.mohamad83@gmail.com',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Calibri',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _navy,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'تمامی حقوق محفوظ است',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Calibri',
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: _burgundy,
          foregroundColor: Colors.white,
          onPressed: () => _openItemFormDialog(),
          child: const Icon(Icons.add),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 84),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'جستجوی وسیله، توضیحات یا محل...',
                        prefixIcon: const Icon(Icons.search, color: _navy),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _rooms.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.45,
                      ),
                      itemBuilder: (context, index) {
                        final room = _rooms[index];
                        final isSelected =
                            _selectedRoomId == room.id && _searchQuery.isEmpty;
                        final count =
                            _items.where((i) => i.roomId == room.id).length;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedRoomId = room.id;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected ? room.accentColor : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: room.accentColor,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      room.icon,
                                      color: isSelected
                                          ? Colors.white
                                          : room.accentColor,
                                      size: 26,
                                    ),
                                    InkWell(
                                      onTap: () => _editRoomName(room),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.edit_rounded,
                                          size: 18,
                                          color: isSelected
                                              ? Colors.white
                                              : room.accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        room.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Calibri',
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$count',
                                      style: TextStyle(
                                        fontFamily: 'Calibri',
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.white70
                                            : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'نتایج جستجو'
                              : 'وسایل ${_selectedRoomId != null ? _roomTitleById(_selectedRoomId!) : 'همه بخش‌ها'}',
                          style: const TextStyle(
                            fontFamily: 'Calibri',
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: _navy,
                          ),
                        ),
                        Text(
                          '${_filteredItems.length} مورد',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_filteredItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'وسیله‌ای در این بخش پیدا نشد.',
                            style: TextStyle(color: Colors.black54),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = _filteredItems[index];
                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: const Icon(Icons.place_outlined,
                                  color: _burgundy),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontFamily: 'Calibri',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('محل: ${_roomTitleById(item.roomId)}'),
                                  if (item.description.isNotEmpty)
                                    Text(
                                      item.description,
                                      style: const TextStyle(
                                          color: Colors.black54, fontSize: 12.5),
                                    ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        color: _navy),
                                    tooltip: 'ویرایش وسیله',
                                    onPressed: () =>
                                        _openItemFormDialog(existingItem: item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: _burgundy),
                                    tooltip: 'حذف وسیله',
                                    onPressed: () => _deleteItem(item),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

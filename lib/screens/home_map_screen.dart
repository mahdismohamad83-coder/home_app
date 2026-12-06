import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'login_screen.dart';

class HomeItem {
  final String id;
  final String name;
  final String roomId;

  const HomeItem({
    required this.id,
    required this.name,
    required this.roomId,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'roomId': roomId,
        'createdAt': FieldValue.serverTimestamp(),
      };

  factory HomeItem.fromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
    return HomeItem(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      roomId: (data['roomId'] ?? 'living').toString(),
    );
  }
}

class RoomSection {
  final String id;
  String title;
  final bool isEditable;
  final IconData icon;
  final Color accentColor;

  RoomSection({
    required this.id,
    required this.title,
    required this.isEditable,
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
  String _customRoomTitle = 'بخش دلخواه';
  String? _selectedRoomId = 'living';
  bool _isLoading = true;

  late final List<RoomSection> _rooms;
  List<HomeItem> _items = [];

  StreamSubscription? _metaSub;
  StreamSubscription? _itemsSub;

  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      return user.uid;
    }
    final emailKey = (widget.userEmail ?? 'guest').replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'local_$emailKey';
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
        isEditable: false,
        icon: Icons.weekend_rounded,
        accentColor: _burgundy,
      ),
      RoomSection(
        id: 'bedroom',
        title: 'اتاق خواب‌ها',
        isEditable: false,
        icon: Icons.bed_rounded,
        accentColor: _navy,
      ),
      RoomSection(
        id: 'kitchen',
        title: 'آشپزخانه',
        isEditable: false,
        icon: Icons.kitchen_rounded,
        accentColor: const Color(0xFF8C2D42),
      ),
      RoomSection(
        id: 'custom',
        title: _customRoomTitle,
        isEditable: true,
        icon: Icons.grid_view_rounded,
        accentColor: const Color(0xFF233D6B),
      ),
    ];
    _startCloudSync();
  }

  Future<void> _startCloudSync() async {
    try {
      final snap = await _homeDoc.get();
      if (!snap.exists) {
        await _homeDoc.set({
          'homeTitle': 'خانه من',
          'customRoomTitle': 'بخش دلخواه',
          'email': widget.userEmail ?? FirebaseAuth.instance.currentUser?.email ?? 'guest',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final existingItems = await _itemsCol.limit(1).get();
        if (existingItems.docs.isEmpty) {
          final defaults = [
            {'name': 'کنترل تلویزیون', 'roomId': 'living'},
            {'name': 'شارژر گوشی', 'roomId': 'bedroom'},
            {'name': 'کلید یدک', 'roomId': 'kitchen'},
            {'name': 'پاسپورت و مدارک', 'roomId': 'custom'},
          ];
          for (final item in defaults) {
            await _itemsCol.add({
              ...item,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }

      _metaSub = _homeDoc.snapshots().listen((docSnap) {
        if (!mounted || !docSnap.exists) return;
        final raw = docSnap.data();
        final data = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
        final newHomeTitle = (data['homeTitle'] ?? 'خانه من').toString();
        final newCustomTitle = (data['customRoomTitle'] ?? 'بخش دلخواه').toString();
        setState(() {
          _homeTitle = newHomeTitle.isEmpty ? 'خانه من' : newHomeTitle;
          _customRoomTitle = newCustomTitle.isEmpty ? 'بخش دلخواه' : newCustomTitle;
          _rooms[3].title = _customRoomTitle;
          _isLoading = false;
        });
      }, onError: (_) {
        if (mounted) setState(() => _isLoading = false);
      });

      _itemsSub = _itemsCol.orderBy('createdAt', descending: false).snapshots().listen(
        (querySnap) {
          if (!mounted) return;
          setState(() {
            _items = querySnap.docs.map((d) => HomeItem.fromDoc(d)).toList();
            _isLoading = false;
          });
        },
        onError: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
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
              style: ElevatedButton.styleFrom(backgroundColor: _navy, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() => _homeTitle = result);
      try {
        await _homeDoc.set({
          'homeTitle': result,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا در ذخیره نام خانه: $e')),
          );
        }
      }
    }
  }

  Future<void> _editCustomRoomName(RoomSection room) async {
    final controller = TextEditingController(text: room.title);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'نام‌گذاری بخش چهارم',
            style: TextStyle(fontFamily: 'Calibri', fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'نام بخش مورد نظر',
              hintText: 'مثلاً: بالکن، انباری، دفتر کار...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('لغو'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _burgundy, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        room.title = result;
        _customRoomTitle = result;
      });
      try {
        await _homeDoc.set({
          'customRoomTitle': result,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا در ذخیره نام بخش: $e')),
          );
        }
      }
    }
  }

  Future<void> _addItemDialog() async {
    final nameController = TextEditingController();
    String chosenRoomId = _selectedRoomId ?? _rooms.first.id;

    final created = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text(
              'افزودن وسیله جدید',
              style: TextStyle(fontFamily: 'Calibri', fontWeight: FontWeight.bold),
            ),
            content: Column(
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
                DropdownButtonFormField<String>(
                  value: chosenRoomId,
                  decoration: const InputDecoration(
                    labelText: 'بخش / اتاق',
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
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('لغو'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _navy, foregroundColor: Colors.white),
                onPressed: () {
                  if (nameController.text.trim().isNotEmpty) {
                    Navigator.pop(context, true);
                  }
                },
                child: const Text('افزودن'),
              ),
            ],
          ),
        ),
      ),
    );

    if (created == true) {
      final cleanName = nameController.text.trim();
      setState(() => _selectedRoomId = chosenRoomId);
      try {
        await _itemsCol.add({
          'name': cleanName,
          'roomId': chosenRoomId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا در ذخیره وسیله: $e')),
          );
        }
      }
    }
  }

  Future<void> _deleteItem(HomeItem item) async {
    setState(() {
      _items.removeWhere((element) => element.id == item.id);
    });
    try {
      await _itemsCol.doc(item.id).delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('«${item.name}» حذف شد'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در حذف وسیله: $e')),
        );
      }
    }
  }

  Future<void> _signOut() async {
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
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = _items[index];
                              return ListTile(
                                leading: const Icon(Icons.inventory_2_outlined, color: _burgundy),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text('بخش: ${_roomTitleById(item.roomId)}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: _burgundy),
                                  tooltip: 'حذف وسیله',
                                  onPressed: () async {
                                    await _deleteItem(item);
                                    setSheetState(() {});
                                  },
                                ),
                                onTap: () {
                                  setState(() => _selectedRoomId = item.roomId);
                                  Navigator.pop(context);
                                },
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
      final matchesRoom = q.isNotEmpty || _selectedRoomId == null || item.roomId == _selectedRoomId;
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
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
                icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.white),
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
                    const Icon(Icons.home_work_rounded, color: Colors.white, size: 36),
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
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.list_alt_rounded, color: _navy),
                title: const Text(
                  'لیست کلیه وسایل',
                  style: TextStyle(fontFamily: 'Calibri', fontWeight: FontWeight.bold),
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
          onPressed: _addItemDialog,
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
                        hintText: 'جستجوی وسیله یا بخش...',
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
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.45,
                      ),
                      itemBuilder: (context, index) {
                        final room = _rooms[index];
                        final isSelected = _selectedRoomId == room.id && _searchQuery.isEmpty;
                        final count = _items.where((i) => i.roomId == room.id).length;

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
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      room.icon,
                                      color: isSelected ? Colors.white : room.accentColor,
                                      size: 26,
                                    ),
                                    if (room.isEditable)
                                      InkWell(
                                        onTap: () => _editCustomRoomName(room),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.edit_rounded,
                                            size: 18,
                                            color: isSelected ? Colors.white : room.accentColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        room.title,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Calibri',
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: isSelected ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$count',
                                      style: TextStyle(
                                        fontFamily: 'Calibri',
                                        fontWeight: FontWeight.bold,
                                        color: isSelected ? Colors.white70 : Colors.black54,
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
                              leading: const Icon(Icons.place_outlined, color: _burgundy),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontFamily: 'Calibri',
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text('بخش: ${_roomTitleById(item.roomId)}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: _burgundy),
                                tooltip: 'حذف وسیله',
                                onPressed: () => _deleteItem(item),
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

import 'package:flutter/material.dart';
import '../models/room_item.dart';

class HomeMapScreen extends StatefulWidget {
  const HomeMapScreen({super.key});

  @override
  State<HomeMapScreen> createState() => _HomeMapScreenState();
}

class _HomeMapScreenState extends State<HomeMapScreen> {
  final List<RoomZone> _rooms = initialRooms
      .map(
        (r) => RoomZone(
          id: r.id,
          title: r.title,
          subtitle: r.subtitle,
          color: r.color,
          borderColor: r.borderColor,
          icon: r.icon,
          items: List<HomeItem>.from(r.items),
        ),
      )
      .toList();

  String? _hoveredRoomId;
  RoomZone? _selectedRoom;
  String? _userEmail;
  String? _userName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      _userEmail = args['email'] as String?;
      _userName = args['displayName'] as String?;
    }
  }

  void _openRoomSheet(int roomIndex) {
    final room = _rooms[roomIndex];
    setState(() => _selectedRoom = room);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RoomItemsModal(
        room: room,
        onAddItem: (name, note) {
          setState(() {
            room.items.add(
              HomeItem(
                id: '${room.id}_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                note: note.isEmpty ? 'ثبت‌شده در ${room.title}' : note,
                icon: Icons.inventory_2_rounded,
              ),
            );
          });
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() => _selectedRoom = null);
      }
    });
  }

  Widget _buildRoomCard(int index) {
    final room = _rooms[index];
    final bool isHighlighted =
        _hoveredRoomId == room.id || _selectedRoom?.id == room.id;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hoveredRoomId = room.id),
      onExit: (_) => setState(() {
        if (_hoveredRoomId == room.id) _hoveredRoomId = null;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _hoveredRoomId = room.id),
        onTapUp: (_) {
          Future.delayed(const Duration(milliseconds: 120), () {
            if (mounted) setState(() => _hoveredRoomId = null);
          });
          _openRoomSheet(index);
        },
        onTapCancel: () => setState(() => _hoveredRoomId = null),
        child: AnimatedScale(
          scale: isHighlighted ? 1.07 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: room.color,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: room.borderColor,
                width: isHighlighted ? 3.0 : 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: room.borderColor
                      .withOpacity(isHighlighted ? 0.30 : 0.14),
                  blurRadius: isHighlighted ? 18 : 8,
                  offset: Offset(0, isHighlighted ? 8 : 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.85),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    room.icon,
                    size: 32,
                    color: room.borderColor,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  room.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2430),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${room.items.length} وسیله',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black.withOpacity(0.65),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'نقشه خانه من',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'خروج به صفحه ورود',
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/login'),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_userEmail != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EAF6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_user_rounded,
                              size: 18, color: Color(0xFF3F51B5)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${_userName ?? 'کاربر'}: $_userEmail',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E2235),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const Text(
                    'روی هر بخش خانه برو یا لمس کن تا لیست وسایلش باز شود',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF5D6577),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(32),
                      border:
                          Border.all(color: const Color(0xFFE2E6F2), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.home_rounded,
                                  color: Color(0xFFEF6C00)),
                              SizedBox(width: 8),
                              Text(
                                'خانه رنگی و تعاملی',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFBF360C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _rooms.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.96,
                          ),
                          itemBuilder: (context, index) => _buildRoomCard(index),
                        ),
                      ],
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

class _RoomItemsModal extends StatefulWidget {
  final RoomZone room;
  final void Function(String name, String note) onAddItem;

  const _RoomItemsModal({
    required this.room,
    required this.onAddItem,
  });

  @override
  State<_RoomItemsModal> createState() => _RoomItemsModalState();
}

class _RoomItemsModalState extends State<_RoomItemsModal> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('افزودن وسیله به ${widget.room.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'نام وسیله',
                  hintText: 'مثلاً: کلید اتاق',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'محل دقیق (اختیاری)',
                  hintText: 'مثلاً: روی میز یا کشو',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لغو'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                widget.onAddItem(name, noteCtrl.text.trim());
                setState(() {});
                Navigator.pop(ctx);
              },
              child: const Text('ثبت'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = widget.room.items.where((item) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.note.toLowerCase().contains(q);
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: widget.room.color,
                  child: Icon(widget.room.icon, color: widget.room.borderColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'وسایل ${widget.room.title}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.room.subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'افزودن وسیله',
                  onPressed: _showAddDialog,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'جستجو در وسایل ${widget.room.title}...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF5F7FC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: filteredItems.isEmpty
                  ? const Center(
                      child: Text(
                        'وسیله‌ای با این نام پیدا نشد',
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        return Container(
                          decoration: BoxDecoration(
                            color: widget.room.color.withOpacity(0.28),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: widget.room.borderColor.withOpacity(0.35)),
                          ),
                          child: ListTile(
                            leading:
                                Icon(item.icon, color: widget.room.borderColor),
                            title: Text(
                              item.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(item.note),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

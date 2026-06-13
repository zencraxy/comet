import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Comet Committee - Chit Fund Manager',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090D16),
        cardColor: const Color(0xFF161E31),
        primaryColor: const Color(0xFF6366F1),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6366F1),
          secondary: Color(0xFFA855F7),
          surface: Color(0xFF161E31),
          background: Color(0xFF090D16),
          error: Color(0xFFEF4444),
        ),
        fontFamily: 'Plus Jakarta Sans',
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF6366F1),
                ),
              ),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return ChitFundManagerScreen(firebaseUser: snapshot.data!);
          }
          return const AuthScreen();
        },
      ),
    );
  }
}

// --- DATA MODELS ---

class UserProfile {
  String name;
  String phone;
  Color avatarColor;

  UserProfile({
    required this.name,
    required this.phone,
    required this.avatarColor,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'avatarColor': avatarColor.value,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      avatarColor: Color(map['avatarColor'] as int? ?? 0xFF6366F1),
    );
  }
}

class Member {
  final int id;
  String name;
  String phone;
  bool paid;
  int? wonRound;

  Member({
    required this.id,
    required this.name,
    required this.phone,
    this.paid = false,
    this.wonRound,
  });

  Member copyWith({
    int? id,
    String? name,
    String? phone,
    bool? paid,
    int? wonRound,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      paid: paid ?? this.paid,
      wonRound: wonRound ?? this.wonRound,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'paid': paid,
      'wonRound': wonRound,
    };
  }

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['id'] as int,
      name: map['name'] as String,
      phone: map['phone'] as String,
      paid: map['paid'] as bool? ?? false,
      wonRound: map['wonRound'] as int?,
    );
  }
}

class RoundHistory {
  final int round;
  final int winnerId;
  final String winnerName;
  final String date;
  final int pool;

  RoundHistory({
    required this.round,
    required this.winnerId,
    required this.winnerName,
    required this.date,
    required this.pool,
  });

  Map<String, dynamic> toMap() {
    return {
      'round': round,
      'winnerId': winnerId,
      'winnerName': winnerName,
      'date': date,
      'pool': pool,
    };
  }

  factory RoundHistory.fromMap(Map<String, dynamic> map) {
    return RoundHistory(
      round: map['round'] as int,
      winnerId: map['winnerId'] as int,
      winnerName: map['winnerName'] as String,
      date: map['date'] as String,
      pool: map['pool'] as int,
    );
  }
}

class Committee {
  final String id;
  String title;
  int monthlyContribution;
  DateTime startDate;
  int totalMembers;
  int currentRound;
  List<Member> members;
  List<RoundHistory> history;

  Committee({
    required this.id,
    required this.title,
    required this.monthlyContribution,
    required this.startDate,
    required this.totalMembers,
    this.currentRound = 1,
    required this.members,
    required this.history,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'monthlyContribution': monthlyContribution,
      'startDate': startDate.toIso8601String(),
      'totalMembers': totalMembers,
      'currentRound': currentRound,
      'members': members.map((m) => m.toMap()).toList(),
      'history': history.map((h) => h.toMap()).toList(),
    };
  }

  factory Committee.fromMap(Map<String, dynamic> map) {
    return Committee(
      id: map['id'] as String,
      title: map['title'] as String,
      monthlyContribution: map['monthlyContribution'] as int,
      startDate: DateTime.parse(map['startDate'] as String),
      totalMembers: map['totalMembers'] as int,
      currentRound: map['currentRound'] as int? ?? 1,
      members: (map['members'] as List<dynamic>?)
              ?.map((m) => Member.fromMap(Map<String, dynamic>.from(m)))
              .toList() ??
          [],
      history: (map['history'] as List<dynamic>?)
              ?.map((h) => RoundHistory.fromMap(Map<String, dynamic>.from(h)))
              .toList() ??
          [],
    );
  }
}

// --- CUSTOM CONFETTI ANIMATION ---

class ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  Color color;
  double size;
  double rotation;
  double rotationSpeed;

  ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.size,
    required this.rotation,
    required this.rotationSpeed,
  });

  void update() {
    x += vx;
    y += vy;
    vy += 0.2; // Gravity
    vx *= 0.98; // Air resistance drag
    rotation += rotationSpeed;
  }
}

class ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;

  ConfettiPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      paint.color = p.color;
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ConfettiWidget extends StatefulWidget {
  final bool isPlaying;
  const ConfettiWidget({super.key, required this.isPlaying});

  @override
  State<ConfettiWidget> createState() => _ConfettiWidgetState();
}

class _ConfettiWidgetState extends State<ConfettiWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<ConfettiParticle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..addListener(_updateParticles);
    if (widget.isPlaying) {
      _startConfetti();
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !oldWidget.isPlaying) {
      _startConfetti();
    }
  }

  void _startConfetti() {
    _particles.clear();
    _controller.repeat();
    
    // Spawn 120 colorful particles from random positions
    for (int i = 0; i < 120; i++) {
      _particles.add(ConfettiParticle(
        x: 0, // Will be updated on layout center
        y: 0, 
        vx: (_random.nextDouble() - 0.5) * 14,
        vy: -(_random.nextDouble() * 12 + 6),
        color: HSVColor.fromAHSV(1.0, _random.nextDouble() * 360, 0.85, 0.95).toColor(),
        size: _random.nextDouble() * 9 + 6,
        rotation: _random.nextDouble() * pi * 2,
        rotationSpeed: (_random.nextDouble() - 0.5) * 0.3,
      ));
    }

    // Automatically stop particle calculations after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _controller.stop();
        setState(() {
          _particles.clear();
        });
      }
    });
  }

  void _updateParticles() {
    if (!mounted) return;
    setState(() {
      for (final p in _particles) {
        p.update();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPlaying && _particles.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_particles.isNotEmpty && _particles[0].x == 0 && _particles[0].y == 0) {
          final cx = constraints.maxWidth / 2;
          final cy = constraints.maxHeight * 0.45;
          for (final p in _particles) {
            p.x = cx;
            p.y = cy;
          }
        }
        return CustomPaint(
          size: Size.infinite,
          painter: ConfettiPainter(_particles),
        );
      },
    );
  }
}

// --- MAIN CONTROLLER WIDGET ---

class ChitFundManagerScreen extends StatefulWidget {
  final User firebaseUser;
  const ChitFundManagerScreen({super.key, required this.firebaseUser});

  @override
  State<ChitFundManagerScreen> createState() => _ChitFundManagerScreenState();
}

class _ChitFundManagerScreenState extends State<ChitFundManagerScreen> with SingleTickerProviderStateMixin {
  // Navigation: 0 = Committees (Chats), 1 = Profile, 2 = Settings
  int _activeTab = 0;

  // Selected Scoped View: Scopes details to a single committee
  String? _selectedCommitteeId;

  // Profile State
  late UserProfile _profile;

  // Global App Settings State
  String _currencySymbol = '₹';
  bool _pushNotifications = true;
  bool _smsAlerts = false;
  bool _emailReceipts = true;

  // Central Database List
  List<Committee> _committees = [];

  // Controllers
  final _searchController = TextEditingController();
  final _newCommitteeTitleController = TextEditingController();
  final _newCommitteeContributionController = TextEditingController(text: '5000');
  final _profileNameController = TextEditingController();
  final _profilePhoneController = TextEditingController();
  
  // Scoped detail controller
  final _memberSearchController = TextEditingController();

  // Dialog Slot allocation controllers
  int _newCommitteeSlotsCount = 8;
  DateTime _newCommitteeStartDate = DateTime.now();
  final List<TextEditingController> _newSlotNameControllers = [];
  final List<TextEditingController> _newSlotPhoneControllers = [];
  final List<bool> _newSlotIsMeFlags = [];

  // Raffle State variables
  bool _isDrawing = false;
  String _cyclingName = '';
  Member? _roundWinner;
  bool _showConfetti = false;
  late AnimationController _drumSpinController;

  // Filters
  String _memberFilterTab = 'all';
  String _memberSearchQuery = '';
   String _committeeSearchQuery = '';

  StreamSubscription? _committeesSubscription;
  StreamSubscription? _profileSubscription;

  @override
  void initState() {
    super.initState();
    _drumSpinController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    final String emailName = widget.firebaseUser.email != null
        ? widget.firebaseUser.email!.split('@')[0]
        : 'Comet Member';
    final String formattedName = emailName.isNotEmpty
        ? '${emailName[0].toUpperCase()}${emailName.substring(1)}'
        : 'Comet Member';
    final name = widget.firebaseUser.displayName ?? formattedName;
    final phone = widget.firebaseUser.phoneNumber ?? '9876543210';
    _profile = UserProfile(
      name: name,
      phone: phone,
      avatarColor: const Color(0xFF6366F1),
    );
    _profileNameController.text = _profile.name;
    _profilePhoneController.text = _profile.phone;
    
    _initializeNewCommitteeSlotControllers();
    _subscribeToCommittees();
    _subscribeToProfile();
  }

  @override
  void dispose() {
    _committeesSubscription?.cancel();
    _profileSubscription?.cancel();
    _drumSpinController.dispose();
    _searchController.dispose();
    _newCommitteeTitleController.dispose();
    _newCommitteeContributionController.dispose();
    _profileNameController.dispose();
    _profilePhoneController.dispose();
    _memberSearchController.dispose();
    _clearNewCommitteeControllers();
    super.dispose();
  }

  void _subscribeToProfile() {
    final uid = widget.firebaseUser.uid;
    _profileSubscription = FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('profile')
        .onValue
        .listen((event) {
      final data = event.snapshot.value as Map?;
      if (data != null) {
        final loaded = UserProfile.fromMap(Map<String, dynamic>.from(data));
        if (mounted) {
          setState(() {
            _profile = loaded;
            _profileNameController.text = loaded.name;
            _profilePhoneController.text = loaded.phone;
          });
        }
      }
    });
  }

  Future<void> _saveProfileToRTDB() async {
    final uid = widget.firebaseUser.uid;
    _profile.name = _profileNameController.text.trim();
    _profile.phone = _profilePhoneController.text.trim();
    await FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('profile')
        .set(_profile.toMap());

    try {
      await widget.firebaseUser.updateDisplayName(_profile.name);
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
    }
  }

  void _subscribeToCommittees() {
    final uid = widget.firebaseUser.uid;
    _committeesSubscription = FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('committees')
        .onValue
        .listen((event) {
      final Map<dynamic, dynamic>? data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null || data.isEmpty) {
        _seedDefaultMockDataToRTDB();
      } else {
        final List<Committee> loaded = [];
        data.forEach((key, val) {
          final Map<String, dynamic> cMap = Map<String, dynamic>.from(val as Map);
          cMap['id'] = key as String;
          loaded.add(Committee.fromMap(cMap));
        });
        
        if (mounted) {
          setState(() {
            _committees = loaded;
          });
        }
      }
    });
  }

  Future<void> _seedDefaultMockDataToRTDB() async {
    final uid = widget.firebaseUser.uid;
    final ref = FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('committees');

    final mock = [
      Committee(
        id: 'c-1',
        title: 'Office Gold Circle',
        monthlyContribution: 10000,
        startDate: DateTime.now().subtract(const Duration(days: 60)),
        totalMembers: 8,
        currentRound: 3,
        members: [
          Member(id: 1, name: 'Amit Patel (Slot 1)', phone: '9876543210', paid: true, wonRound: null),
          Member(id: 2, name: 'Amit Patel (Slot 2)', phone: '9876543210', paid: false, wonRound: null),
          Member(id: 3, name: 'Sunita Sharma', phone: '9876543220', paid: true, wonRound: 1),
          Member(id: 4, name: 'Rajesh Kumar', phone: '9876543230', paid: true, wonRound: 2),
          Member(id: 5, name: 'Priya Nair', phone: '9876543240', paid: false, wonRound: null),
          Member(id: 6, name: 'Neha Gupta', phone: '9876543250', paid: true, wonRound: null),
          Member(id: 7, name: 'Vikram Malhotra', phone: '9876543260', paid: false, wonRound: null),
          Member(id: 8, name: 'Deepika Rao', phone: '9876543270', paid: true, wonRound: null),
        ],
        history: [
          RoundHistory(round: 2, winnerId: 4, winnerName: 'Rajesh Kumar', date: '2026-05-10', pool: 80000),
          RoundHistory(round: 1, winnerId: 3, winnerName: 'Sunita Sharma', date: '2026-04-10', pool: 80000),
        ],
      ),
      Committee(
        id: 'c-2',
        title: 'Weekend Tea Club',
        monthlyContribution: 2000,
        startDate: DateTime.now().subtract(const Duration(days: 30)),
        totalMembers: 5,
        currentRound: 2,
        members: [
          Member(id: 1, name: 'Amit Patel', phone: '9876543210', paid: true, wonRound: null),
          Member(id: 2, name: 'Aisha Siddiqui', phone: '9876543280', paid: true, wonRound: null),
          Member(id: 3, name: 'Vijay Raghavan', phone: '9876543290', paid: true, wonRound: 1),
          Member(id: 4, name: 'Manoj Patil', phone: '9876543300', paid: false, wonRound: null),
          Member(id: 5, name: 'Sneha Iyer', phone: '9876543310', paid: false, wonRound: null),
        ],
        history: [
          RoundHistory(round: 1, winnerId: 3, winnerName: 'Vijay Raghavan', date: '2026-05-15', pool: 10000),
        ],
      ),
    ];

    final Map<String, Map<String, dynamic>> updates = {};
    for (final c in mock) {
      updates[c.id] = c.toMap();
    }
    await ref.update(updates);
  }

  Future<void> _updateCommitteeInRTDB(Committee committee) async {
    final uid = widget.firebaseUser.uid;
    await FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('committees')
        .child(committee.id)
        .set(committee.toMap());
  }

  Future<void> _resetRTDBData() async {
    final uid = widget.firebaseUser.uid;
    await FirebaseDatabase.instance
        .ref('users')
        .child(uid)
        .child('committees')
        .remove();
  }

  void _initializeNewCommitteeSlotControllers() {
    _clearNewCommitteeControllers();
    for (int i = 0; i < _newCommitteeSlotsCount; i++) {
      _newSlotNameControllers.add(TextEditingController());
      _newSlotPhoneControllers.add(TextEditingController());
      _newSlotIsMeFlags.add(false);
    }
  }

  void _clearNewCommitteeControllers() {
    for (final c in _newSlotNameControllers) {
      c.dispose();
    }
    for (final c in _newSlotPhoneControllers) {
      c.dispose();
    }
    _newSlotNameControllers.clear();
    _newSlotPhoneControllers.clear();
    _newSlotIsMeFlags.clear();
  }

  void _toggleSlotIsMe(int index, bool? val) {
    if (val == null) return;
    setState(() {
      _newSlotIsMeFlags[index] = val;
      if (val) {
        // Pre-fill user profile info for this slot
        final count = _newSlotIsMeFlags.take(index + 1).where((f) => f).length;
        _newSlotNameControllers[index].text = count > 1 ? '${_profile.name} (Slot $count)' : _profile.name;
        _newSlotPhoneControllers[index].text = _profile.phone;
      } else {
        _newSlotNameControllers[index].clear();
        _newSlotPhoneControllers[index].clear();
      }
    });
  }

  void _updateNewCommitteeSlotsLength(int count) {
    if (count == _newCommitteeSlotsCount) return;
    setState(() {
      if (count < _newCommitteeSlotsCount) {
        for (int i = _newCommitteeSlotsCount - 1; i >= count; i--) {
          _newSlotNameControllers[i].dispose();
          _newSlotPhoneControllers[i].dispose();
        }
        _newSlotNameControllers.removeRange(count, _newCommitteeSlotsCount);
        _newSlotPhoneControllers.removeRange(count, _newCommitteeSlotsCount);
        _newSlotIsMeFlags.removeRange(count, _newCommitteeSlotsCount);
      } else {
        for (int i = _newCommitteeSlotsCount; i < count; i++) {
          _newSlotNameControllers.add(TextEditingController());
          _newSlotPhoneControllers.add(TextEditingController());
          _newSlotIsMeFlags.add(false);
        }
      }
      _newCommitteeSlotsCount = count;
    });
  }

  void _createNewCommittee() {
    final title = _newCommitteeTitleController.text.trim();
    final contrib = int.tryParse(_newCommitteeContributionController.text) ?? 0;

    if (title.isEmpty || contrib <= 0) return;

    final List<Member> slots = [];
    for (int i = 0; i < _newCommitteeSlotsCount; i++) {
      final name = _newSlotNameControllers[i].text.trim();
      final phone = _newSlotPhoneControllers[i].text.trim();
      slots.add(Member(
        id: i + 1,
        name: name.isNotEmpty ? name : 'Member ${i + 1}',
        phone: phone.isNotEmpty ? phone : 'Phone ${i + 1}',
        paid: false,
        wonRound: null,
      ));
    }

    final newCommittee = Committee(
      id: 'c-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      monthlyContribution: contrib,
      startDate: _newCommitteeStartDate,
      totalMembers: _newCommitteeSlotsCount,
      members: slots,
      history: [],
    );

    _updateCommitteeInRTDB(newCommittee);
    _newCommitteeTitleController.clear();
    _newCommitteeContributionController.text = '5000';
    _initializeNewCommitteeSlotControllers();
    Navigator.pop(context);
  }

  void _conductLuckyDraw(Committee committee) {
    final eligible = committee.members.where((m) => m.wonRound == null).toList();
    if (eligible.isEmpty) return;

    setState(() {
      _isDrawing = true;
      _showConfetti = false;
      _cyclingName = '';
      _roundWinner = null;
    });
    _drumSpinController.repeat();

    int stepCount = 0;
    const maxSteps = 25;
    final random = Random();

    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _cyclingName = eligible[random.nextInt(eligible.length)].name;
      });
      stepCount++;

      if (stepCount >= maxSteps) {
        timer.cancel();
        _drumSpinController.stop();

        final winner = eligible[random.nextInt(eligible.length)];
        
        setState(() {
          _isDrawing = false;
          _roundWinner = winner;
          _showConfetti = true;

          // Mark winner wonround in list
          for (var m in committee.members) {
            if (m.id == winner.id) {
              m.wonRound = committee.currentRound;
            }
          }

          // Add to History
          final poolVal = committee.monthlyContribution * committee.totalMembers;
          committee.history.insert(
            0,
            RoundHistory(
              round: committee.currentRound,
              winnerId: winner.id,
              winnerName: winner.name,
              date: DateTime.now().toLocal().toString().substring(0, 10),
              pool: poolVal,
            ),
          );
        });
        _updateCommitteeInRTDB(committee);
      }
    });
  }

  void _advanceNextRound(Committee committee) {
    if (committee.currentRound >= committee.totalMembers) return;
    setState(() {
      for (var m in committee.members) {
        m.paid = false;
      }
      committee.currentRound++;
      _roundWinner = null;
      _showConfetti = false;
      _memberFilterTab = 'all';
      _memberSearchQuery = '';
      _memberSearchController.clear();
    });
    _updateCommitteeInRTDB(committee);
  }

  void _resetScopedCommittee(Committee committee) {
    setState(() {
      committee.currentRound = 1;
      committee.history.clear();
      for (var m in committee.members) {
        m.paid = false;
        m.wonRound = null;
      }
      _roundWinner = null;
      _isDrawing = false;
      _showConfetti = false;
      _memberFilterTab = 'all';
      _memberSearchQuery = '';
      _memberSearchController.clear();
    });
    _updateCommitteeInRTDB(committee);
  }

  // Helper Avatar Initials Color Picker
  Color _getAvatarColor(int id) {
    final colors = [
      const Color(0xFFEF4444),
      const Color(0xFFF59E0B),
      const Color(0xFF10B981),
      const Color(0xFF3B82F6),
      const Color(0xFF6366F1),
      const Color(0xFF8B5CF6),
      const Color(0xFFEC4899),
      const Color(0xFF14B8A6),
      const Color(0xFF84CC16),
      const Color(0xFF06B6D4),
    ];
    return colors[id % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    try {
      if (_selectedCommitteeId != null) {
        final selectedCommittee = _committees.firstWhere((c) => c.id == _selectedCommitteeId);
        return Scaffold(
          body: Stack(
            children: [
              _buildDetailedCommitteeView(selectedCommittee),
              ConfettiWidget(isPlaying: _showConfetti),
            ],
          ),
        );
      }

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _buildMainAppBar(),
              Expanded(
                child: IndexedStack(
                  index: _activeTab,
                  children: [
                    _buildCommitteesListTab(),
                    _buildProfileTab(),
                    _buildSettingsTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomNavigationBar(),
      );
    } catch (e, stack) {
      return Scaffold(
        body: Container(
          color: const Color(0xFFEF4444),
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('CRITICAL DIAGNOSTIC REPORT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white)),
                const SizedBox(height: 12),
                Text('Error: $e', style: const TextStyle(fontSize: 16, color: Colors.yellow, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text('Stack Trace:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                Text('$stack', style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Colors.white70)),
              ],
            ),
          ),
        ),
      );
    }
  }

  // --- COMPONENT BUILDERS ---

  Widget _buildMainAppBar() {
    String title = 'Comet Committee';
    if (_activeTab == 1) title = 'My Profile';
    if (_activeTab == 2) title = 'Global Settings';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: _activeTab == 0 ? const Color(0xFF6366F1) : const Color(0xFF1F2937),
                ),
                child: Icon(
                  _activeTab == 0 ? Icons.chat_bubble_outline : _activeTab == 1 ? Icons.account_circle_outlined : Icons.settings_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          if (_activeTab == 0)
            IconButton(
              icon: const Icon(Icons.add, color: Color(0xFF818CF8)),
              onPressed: () => _showCreateCommitteeDialog(),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFF1F2937), width: 1)),
      ),
      child: BottomNavigationBar(
        currentIndex: _activeTab,
        backgroundColor: const Color(0xFF111827),
        selectedItemColor: const Color(0xFF6366F1),
        unselectedItemColor: const Color(0xFF64748B),
        onTap: (index) {
          setState(() {
            _activeTab = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Committees',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_outlined),
            activeIcon: Icon(Icons.account_circle),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // --- TAB 1: COMMITTEES LIST TAB ---

  Widget _buildCommitteesListTab() {
    final filteredCommittees = _committees.where((c) {
      return c.title.toLowerCase().contains(_committeeSearchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        // Search bar
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextFormField(
            decoration: const InputDecoration(
              hintText: 'Search committees...',
              prefixIcon: Icon(Icons.search, size: 18),
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
              border: OutlineInputBorder(),
            ),
            onChanged: (val) {
              setState(() {
                _committeeSearchQuery = val;
              });
            },
          ),
        ),

        // Committee list
        Expanded(
          child: filteredCommittees.isEmpty
              ? _buildEmptyState(
                  icon: Icons.chat_bubble_outline,
                  message: 'No committees found. Create one to get started!',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredCommittees.length,
                  separatorBuilder: (context, idx) => const Divider(color: Color(0xFF1F2937), height: 1),
                  itemBuilder: (context, idx) {
                    final comm = filteredCommittees[idx];
                    
                    // Unpaid counter slots for current user matching their name or phone
                    final unpaidMySlots = comm.members.where((m) => 
                      !m.paid && (m.name.contains(_profile.name) || m.phone == _profile.phone)
                    ).length;

                    final totalPool = comm.monthlyContribution * comm.totalMembers;
                    final initials = comm.title.split(' ').map((e) => e[0]).join().substring(0, min(comm.title.split(' ').length, 2)).toUpperCase();

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      leading: CircleAvatar(
                        backgroundColor: _getAvatarColor(comm.id.hashCode),
                        radius: 24,
                        child: Text(
                          initials,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                        ),
                      ),
                      title: Text(
                        comm.title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          'Round ${comm.currentRound}/${comm.totalMembers} • Pool: $_currencySymbol${totalPool.toString()}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            comm.startDate.toLocal().toString().substring(0, 10),
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(height: 6),
                          if (unpaidMySlots > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$unpaidMySlots Unpaid',
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            )
                          else if (comm.history.any((h) => h.round == comm.currentRound))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                              ),
                              child: const Text(
                                'Draw Done',
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                              ),
                            ),
                        ],
                      ),
                      onTap: () {
                        setState(() {
                          _selectedCommitteeId = comm.id;
                          _roundWinner = null;
                          _isDrawing = false;
                          _showConfetti = false;
                        });
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  // --- TAB 2: PROFILE TAB ---

  Widget _buildProfileTab() {
    int activeCount = _committees.length;
    int totalStake = 0;
    int wonRoundsCount = 0;
    for (final c in _committees) {
      totalStake += c.monthlyContribution;
      for (final m in c.members) {
        final isMe = m.phone == _profile.phone || m.name.toLowerCase().contains(_profile.name.toLowerCase());
        if (isMe && m.wonRound != null) {
          wonRoundsCount++;
        }
      }
    }

    String initials = '';
    if (_profile.name.trim().isNotEmpty) {
      final parts = _profile.name.trim().split(' ');
      if (parts.length > 1) {
        initials = (parts[0][0] + parts[1][0]).toUpperCase();
      } else if (parts[0].isNotEmpty) {
        initials = parts[0][0].toUpperCase();
      }
    }
    if (initials.isEmpty) initials = 'C';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      child: Column(
        children: [
          // Premium Profile Header Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF161E31),
                  const Color(0xFF0F172A).withValues(),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF1E293B)),
              boxShadow: [
                BoxShadow(
                  color: _profile.avatarColor.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                )
              ]
            ),
            child: Column(
              children: [
                // Avatar with Glowing Ring
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _profile.avatarColor, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _profile.avatarColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                      )
                    ]
                  ),
                  child: CircleAvatar(
                    backgroundColor: _profile.avatarColor,
                    radius: 44,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // User Info
                Text(
                  _profile.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Outfit',
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.firebaseUser.email ?? 'no-email@comet.app',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 12),
                
                // Neon Role Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF4F46E5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'Verified Member',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF818CF8),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Dynamic Performance Stats Row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  title: 'Active Pools',
                  value: '$activeCount',
                  icon: Icons.layers_outlined,
                  color: const Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  title: 'Monthly Stake',
                  value: '$_currencySymbol$totalStake',
                  icon: Icons.monetization_on_outlined,
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  title: 'Rounds Won',
                  value: '$wonRoundsCount',
                  icon: Icons.emoji_events_outlined,
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Form Details Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF161E31),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PROFILE DETAILS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF818CF8),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 20),

                // Name field
                const Text(
                  'Full Display Name',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _profileNameController,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person_outline, size: 20, color: Color(0xFF94A3B8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1F2937)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6366F1)),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 16),

                // Phone field
                const Text(
                  'Phone Number',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _profilePhoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.phone_outlined, size: 20, color: Color(0xFF94A3B8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF1F2937)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF6366F1)),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 20),

                // Avatar color theme selector
                const Text(
                  'Avatar Theme Color',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    const Color(0xFF6366F1),
                    const Color(0xFFF59E0B),
                    const Color(0xFF10B981),
                    const Color(0xFFEF4444),
                    const Color(0xFFA855F7),
                    const Color(0xFFEC4899),
                    const Color(0xFF06B6D4),
                  ].map((col) {
                    final active = _profile.avatarColor.value == col.value;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _profile.avatarColor = col;
                        });
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: active
                              ? Border.all(color: Colors.white, width: 3)
                              : Border.all(color: Colors.black26, width: 1),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: col.withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  )
                                ]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),

                // Save button
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF6366F1),
                        _profile.avatarColor,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _profile.avatarColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      )
                    ]
                  ),
                  child: ElevatedButton(
                    onPressed: _saveProfileToRTDB,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Profile Details',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E31),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 20, color: color),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Outfit',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // --- TAB 3: SETTINGS TAB ---

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(20.0),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF1F2937))),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Push Notifications', style: TextStyle(fontSize: 14)),
                  subtitle: const Text('Receive warnings for payments and lucky draws', style: TextStyle(fontSize: 11)),
                  value: _pushNotifications,
                  activeColor: const Color(0xFF6366F1),
                  onChanged: (val) {
                    setState(() {
                      _pushNotifications = val;
                    });
                  },
                ),
                const Divider(color: Color(0xFF1F2937)),
                SwitchListTile(
                  title: const Text('SMS Payment Reminders', style: TextStyle(fontSize: 14)),
                  subtitle: const Text('Send SMS receipt prompts to other members', style: TextStyle(fontSize: 11)),
                  value: _smsAlerts,
                  activeColor: const Color(0xFF6366F1),
                  onChanged: (val) {
                    setState(() {
                      _smsAlerts = val;
                    });
                  },
                ),
                const Divider(color: Color(0xFF1F2937)),
                SwitchListTile(
                  title: const Text('Send Email Receipts', style: TextStyle(fontSize: 14)),
                  subtitle: const Text('Generate transaction receipt logs for clearing', style: TextStyle(fontSize: 11)),
                  value: _emailReceipts,
                  activeColor: const Color(0xFF6366F1),
                  onChanged: (val) {
                    setState(() {
                      _emailReceipts = val;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF1F2937))),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('GLOBAL CURRENCY DISPLAY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _currencySymbol,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '₹', child: Text('₹ Indian Rupee (INR)')),
                    DropdownMenuItem(value: '\$', child: Text('\$ US Dollar (USD)')),
                    DropdownMenuItem(value: '€', child: Text('€ Euro (EUR)')),
                    DropdownMenuItem(value: '£', child: Text('£ British Pound (GBP)')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _currencySymbol = val;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Reset Card
        Card(
          color: Color(0xFFEF4444).withOpacity(0.03),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Color(0xFFEF4444).withOpacity(0.2))),
          child: ListTile(
            title: const Text('Reset All Application Data', style: TextStyle(fontSize: 14, color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
            subtitle: const Text('Erases custom profile settings and restores sample committees', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.delete_forever, color: Color(0xFFEF4444)),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('Confirm Global Reset?'),
                    content: const Text('Are you sure you want to reset all profiles, settings, and registered committees to default mock data?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(context);
                          await _resetRTDBData();

                          final String emailName = widget.firebaseUser.email != null
                              ? widget.firebaseUser.email!.split('@')[0]
                              : 'Comet Member';
                          final String formattedName = emailName.isNotEmpty
                              ? '${emailName[0].toUpperCase()}${emailName.substring(1)}'
                              : 'Comet Member';
                          final name = widget.firebaseUser.displayName ?? formattedName;
                          final phone = widget.firebaseUser.phoneNumber ?? '9876543210';

                          setState(() {
                            _profile.name = name;
                            _profile.phone = phone;
                            _profile.avatarColor = const Color(0xFF6366F1);
                            _profileNameController.text = _profile.name;
                            _profilePhoneController.text = _profile.phone;
                            _currencySymbol = '₹';
                            _pushNotifications = true;
                            _smsAlerts = false;
                            _emailReceipts = true;
                            _activeTab = 0;
                          });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('App data reset successfully.')),
                            );
                          }
                        },
                        style: TextButton.styleFrom(foregroundColor: const Color(0xFFEF4444)),
                        child: const Text('Reset App'),
                      ),
                    ],
                  );
                }
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Sign Out Card
        Card(
          color: const Color(0xFF6366F1).withOpacity(0.03),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: const Color(0xFF6366F1).withOpacity(0.2))),
          child: ListTile(
            title: const Text('Sign Out', style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Text('Signed in as: ${widget.firebaseUser.email}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.logout, color: Color(0xFF6366F1)),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Confirm Sign Out'),
                  content: const Text('Are you sure you want to sign out from Comet Committee?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFF6366F1)),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await FirebaseAuth.instance.signOut();
              }
            },
          ),
        ),
      ],
    );
  }

  // --- DETAILED SCALED COMMITTEE VIEW ---

  Widget _buildDetailedCommitteeView(Committee committee) {
    final poolAmount = committee.monthlyContribution * committee.totalMembers;
    final totalPaidCount = committee.members.where((m) => m.paid).toList().length;
    final unpaidCount = committee.totalMembers - totalPaidCount;
    final roundsRemaining = committee.totalMembers - committee.currentRound;

    // Filter members roster listing
    final filteredMembers = committee.members.where((m) {
      final matchSearch = m.name.toLowerCase().contains(_memberSearchQuery.toLowerCase()) || 
                          m.phone.contains(_memberSearchQuery);
      if (!matchSearch) return false;

      if (_memberFilterTab == 'unpaid') return !m.paid;
      if (_memberFilterTab == 'eligible') return m.wonRound == null;
      if (_memberFilterTab == 'won') return m.wonRound != null;
      return true;
    }).toList();

    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Column(
      children: [
        // Scaffold App bar for detailed committee view
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _selectedCommitteeId = null;
                  });
                },
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: _getAvatarColor(committee.id.hashCode),
                radius: 18,
                child: Text(
                  committee.title.substring(0, 1).toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 11),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    committee.title,
                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Round ${committee.currentRound} of ${committee.totalMembers}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Scroll view content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  children: [
                    // Dashboard widgets row
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _buildMetricCard(
                          title: 'TOTAL MONTHLY POOL',
                          value: '$_currencySymbol${poolAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                          subtitle: '$_currencySymbol${committee.monthlyContribution} / slot monthly',
                          icon: Icons.monetization_on_outlined,
                          iconColor: const Color(0xFF6366F1),
                        ),
                        _buildMetricCard(
                          title: 'ROUND PROGRESS',
                          value: '${committee.currentRound} / ${committee.totalMembers}',
                          subtitle: roundsRemaining == 0 ? 'Final Round' : '$roundsRemaining rounds remaining',
                          icon: Icons.hourglass_empty,
                          iconColor: Colors.amber,
                          showProgress: true,
                          progressPct: committee.currentRound / committee.totalMembers,
                        ),
                        _buildMetricCard(
                          title: 'PAYMENTS CLEARED',
                          value: '$totalPaidCount / ${committee.totalMembers}',
                          subtitle: unpaidCount == 0 ? 'All cleared' : '$unpaidCount pending slots',
                          icon: Icons.check_circle_outline,
                          iconColor: const Color(0xFF10B981),
                        ),
                        _buildMetricCard(
                          title: 'ROUND WINNER STATUS',
                          value: _roundWinner != null 
                              ? _roundWinner!.name 
                              : committee.history.any((h) => h.round == committee.currentRound)
                                  ? committee.history.firstWhere((h) => h.round == committee.currentRound).winnerName
                                  : 'Pending Draw',
                          subtitle: _roundWinner != null 
                              ? 'Winner Declared' 
                              : committee.history.any((h) => h.round == committee.currentRound)
                                  ? 'Winner Declared'
                                  : '${committee.members.where((m) => m.wonRound == null).length} slots eligible',
                          icon: Icons.military_tech,
                          iconColor: Colors.amber,
                          highlighted: _roundWinner != null || committee.history.any((h) => h.round == committee.currentRound),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Roster and Actions sections
                    isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: _buildRosterSection(filteredMembers, unpaidCount, committee)),
                              const SizedBox(width: 16),
                              Expanded(flex: 2, child: _buildActionAndHistoryColumn(unpaidCount, committee)),
                            ],
                          )
                        : Column(
                            children: [
                              _buildRosterSection(filteredMembers, unpaidCount, committee),
                              const SizedBox(height: 16),
                              _buildActionAndHistoryColumn(unpaidCount, committee),
                            ],
                          ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRosterSection(List<Member> filtered, int unpaidCount, Committee committee) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF1F2937))),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Roster slots & payment logs',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2937),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${committee.totalMembers} Slots',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                )
              ],
            ),
            const SizedBox(height: 12),

            // Controls Search and Tabs
            TextFormField(
              controller: _memberSearchController,
              decoration: const InputDecoration(
                hintText: 'Search slots by name or phone...',
                prefixIcon: Icon(Icons.search, size: 18),
                contentPadding: EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) {
                setState(() => _memberSearchQuery = val);
              },
            ),
            const SizedBox(height: 10),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildMemberChip('All', 'all'),
                  const SizedBox(width: 6),
                  _buildMemberChip('Unpaid ($unpaidCount)', 'unpaid'),
                  const SizedBox(width: 6),
                  _buildMemberChip('Eligible (${committee.members.where((m) => m.wonRound == null).length})', 'eligible'),
                  const SizedBox(width: 6),
                  _buildMemberChip('Already Won (${committee.members.where((m) => m.wonRound != null).length})', 'won'),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Roster list view
            filtered.isEmpty
                ? Container(
                    height: 180,
                    alignment: Alignment.center,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 36, color: Color(0xFF64748B)),
                        SizedBox(height: 8),
                        Text('No members match the filters.', style: TextStyle(color: Color(0xFF64748B))),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (context, idx) => const Divider(color: Color(0xFF1F2937), height: 1),
                    itemBuilder: (context, idx) {
                      final member = filtered[idx];
                      final isCurrentWinner = member.wonRound == committee.currentRound;
                      final alreadyWon = member.wonRound != null;
                      final initials = member.name.trim().isNotEmpty
                          ? member.name.trim().split(' ').map((e) => e[0]).join().substring(0, min(member.name.trim().split(' ').length, 2)).toUpperCase()
                          : '';

                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isCurrentWinner 
                              ? const Color(0xFF10B981).withOpacity(0.03)
                              : alreadyWon
                                  ? Colors.amber.withOpacity(0.02)
                                  : Colors.transparent,
                          border: isCurrentWinner 
                              ? Border.all(color: const Color(0xFF10B981).withOpacity(0.3))
                              : alreadyWon
                                  ? Border.all(color: Colors.amber.withOpacity(0.2))
                                  : null,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: _getAvatarColor(member.id),
                              radius: 18,
                              child: Text(
                                initials,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        member.name,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                      ),
                                      const SizedBox(width: 6),
                                      if (isCurrentWinner)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981).withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Row(
                                            children: [
                                              Icon(Icons.military_tech, size: 10, color: Color(0xFF10B981)),
                                              Text('Winner', style: TextStyle(fontSize: 8, color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        )
                                      else if (alreadyWon)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withOpacity(0.15),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.star, size: 10, color: Colors.amber),
                                              Text('Won Rnd ${member.wonRound}', style: const TextStyle(fontSize: 8, color: Colors.amber, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  Text(
                                    member.phone,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  member.paid ? 'Paid' : 'Unpaid',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: member.paid ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                  ),
                                ),
                                Text('$_currencySymbol${committee.monthlyContribution}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                              ],
                            ),
                            const SizedBox(width: 10),
                            Switch(
                              value: member.paid,
                              activeColor: const Color(0xFF10B981),
                              onChanged: (val) {
                                setState(() {
                                  member.paid = val;
                                });
                                _updateCommitteeInRTDB(committee);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  )
          ],
        ),
      ),
    );
  }

  Widget _buildMemberChip(String label, String value) {
    final active = _memberFilterTab == value;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      selected: active,
      selectedColor: const Color(0xFF6366F1).withOpacity(0.2),
      backgroundColor: Colors.transparent,
      side: BorderSide(color: active ? const Color(0xFF6366F1) : const Color(0xFF1F2937)),
      onSelected: (selected) {
        if (selected) {
          setState(() => _memberFilterTab = value);
        }
      },
    );
  }

  Widget _buildActionAndHistoryColumn(int unpaidCount, Committee committee) {
    final doublePool = committee.monthlyContribution * committee.totalMembers;
    final hasActiveDraw = committee.history.any((h) => h.round == committee.currentRound);
    final activeWinner = hasActiveDraw 
        ? committee.members.firstWhere((m) => m.wonRound == committee.currentRound)
        : _roundWinner;

    return Column(
      children: [
        // Lucky Draw Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF1F2937))),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.casino, color: Colors.amber, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Monthly Draw Simulator',
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (!_isDrawing && activeWinner == null) ...[
                  // Idle Draw Screen
                  RotationTransition(
                    turns: _drumSpinController,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF6366F1), width: 3),
                        color: const Color(0xFF6366F1).withOpacity(0.05),
                      ),
                      child: const Icon(Icons.casino, color: Color(0xFF6366F1), size: 36),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Conduct a lucky draw among members who have not won yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 12),
                  if (unpaidCount > 0)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Warning: $unpaidCount slots are unpaid. You can still run the draw if needed.',
                              style: const TextStyle(color: Colors.amber, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () => _conductLuckyDraw(committee),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Run Lucky Draw 🎲', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  )
                ] else if (_isDrawing) ...[
                  // Spinning Draw Screen
                  RotationTransition(
                    turns: _drumSpinController,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFA855F7), width: 3),
                        color: const Color(0xFFA855F7).withOpacity(0.05),
                      ),
                      child: const Icon(Icons.refresh, color: Color(0xFFA855F7), size: 36),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('CYCLING ELIGIBLE MEMBERS...', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                  const SizedBox(height: 4),
                  Text(
                    _cyclingName,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF818CF8),
                    ),
                  ),
                ] else if (activeWinner != null) ...[
                  // Winner Announced Screen
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Colors.amber, Colors.orange]),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.35),
                          blurRadius: 16,
                        )
                      ],
                    ),
                    child: const Icon(Icons.emoji_events, color: Colors.white, size: 24),
                  ),
                  const SizedBox(height: 10),
                  const Text('WINNER PICKED!', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber)),
                  const SizedBox(height: 4),
                  Text(
                    activeWinner.name,
                    style: const TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(activeWinner.phone, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  const SizedBox(height: 8),
                  Text(
                    'Pool Amount: $_currencySymbol${doublePool.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF10B981)),
                  ),
                  const SizedBox(height: 14),
                  if (committee.currentRound < committee.totalMembers)
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: () => _advanceNextRound(committee),
                        icon: const Icon(Icons.chevron_right),
                        label: Text('Proceed to Round ${committee.currentRound + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF10B981).withOpacity(0.2)),
                      ),
                      child: const Text(
                        '🎉 Chit Fund Cycle Completed!',
                        style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    )
                ]
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Scoped Timeline History Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFF1F2937))),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.history, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Cycle History Timeline',
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                committee.history.isEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        alignment: Alignment.center,
                        child: const Text(
                          'No history available yet. Run a draw to start logs.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: committee.history.length,
                        itemBuilder: (context, idx) {
                          final h = committee.history[idx];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                  if (idx != committee.history.length - 1)
                                    Container(
                                      width: 2,
                                      height: 50,
                                      color: const Color(0xFF1F2937),
                                    )
                                ],
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Round ${h.round}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        Text('$_currencySymbol${h.pool}', style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w600, fontSize: 12)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        const Icon(Icons.star, color: Colors.amber, size: 11),
                                        const SizedBox(width: 4),
                                        Text(h.winnerName, style: const TextStyle(color: Color(0xFF818CF8), fontSize: 12)),
                                      ],
                                    ),
                                    Text(h.date, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10)),
                                    const SizedBox(height: 14),
                                  ],
                                ),
                              )
                            ],
                          );
                        },
                      ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Reset Scoped Committee?'),
                            content: const Text(
                              'Are you sure you want to reset this committee cycle? This action will permanently erase all rounds data.'
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _resetScopedCommittee(committee);
                                },
                                style: TextButton.styleFrom(foregroundColor: const Color(0xFFEF4444)),
                                child: const Text('Reset Entirely'),
                              ),
                            ],
                          );
                        }
                      );
                    },
                    icon: const Icon(Icons.delete_forever, size: 14),
                    label: const Text('Reset This Committee', style: TextStyle(fontSize: 11)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Common UI Card metric detail
  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    bool showProgress = false,
    double progressPct = 0.0,
    bool highlighted = false,
  }) {
    return Container(
      width: 275,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161E31),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: highlighted ? const Color(0xFFFFB020).withOpacity(0.4) : const Color(0xFF1F2937)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: highlighted ? const Color(0xFFFFB020) : Colors.white,
                  ),
                ),
                if (showProgress) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progressPct,
                      minHeight: 5,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF6366F1)),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: iconColor, size: 24),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: const Color(0xFF64748B)),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
          ),
        ],
      ),
    );
  }

  // --- DIALOGS ---

  void _showCreateCommitteeDialog() {
    _newCommitteeTitleController.clear();
    _newCommitteeContributionController.text = '5000';
    _newCommitteeSlotsCount = 8;
    _newCommitteeStartDate = DateTime.now();
    _initializeNewCommitteeSlotControllers();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Create New Committee',
                            style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _newCommitteeTitleController,
                        decoration: const InputDecoration(
                          labelText: 'Committee Title',
                          hintText: 'e.g. Monthly Office Fund',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _newCommitteeContributionController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Monthly Contribution',
                                prefixText: '₹ ',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _newCommitteeSlotsCount,
                              decoration: const InputDecoration(
                                labelText: 'Total Slots/Shares',
                                border: OutlineInputBorder(),
                              ),
                              items: List.generate(19, (i) => i + 2).map((val) {
                                return DropdownMenuItem<int>(
                                  value: val,
                                  child: Text('$val Slots'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setDialogState(() {
                                    _updateNewCommitteeSlotsLength(val);
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Start Date selection
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _newCommitteeStartDate,
                            firstDate: DateTime.now().subtract(const Duration(days: 365)),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setDialogState(() {
                              _newCommitteeStartDate = picked;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade700),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Start Date: ${_newCommitteeStartDate.toLocal().toString().substring(0, 10)}'),
                              const Icon(Icons.calendar_today, size: 16, color: Color(0xFF94A3B8)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Roster setup header
                      const Text(
                        'Allocate Slots (Add members / assign multiple to yourself)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF818CF8)),
                      ),
                      const SizedBox(height: 8),

                      // Allocator dynamic slot checklist inputs
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _newCommitteeSlotsCount,
                        itemBuilder: (context, idx) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white10,
                                      ),
                                      child: Text(
                                        '${idx + 1}',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _newSlotNameControllers[idx],
                                        enabled: !_newSlotIsMeFlags[idx],
                                        decoration: const InputDecoration(
                                          hintText: 'Member Name',
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _newSlotPhoneControllers[idx],
                                        enabled: !_newSlotIsMeFlags[idx],
                                        keyboardType: TextInputType.phone,
                                        decoration: const InputDecoration(
                                          hintText: 'Phone',
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    const SizedBox(width: 32),
                                    SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: Checkbox(
                                        value: _newSlotIsMeFlags[idx],
                                        onChanged: (val) {
                                          setDialogState(() {
                                            _toggleSlotIsMe(idx, val);
                                          });
                                        },
                                      ),
                                    ),
                                    const Text('Assign to myself', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _createNewCommittee,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text('Create Committee & Slots', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// --- PREMIUM AUTHENTICATION SCREEN ---

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  
  String? _errorMessage;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _toggleAuthMode() {
    setState(() {
      _isLogin = !_isLogin;
      _errorMessage = null;
    });
    _fadeController.reset();
    _fadeController.forward();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isLogin) {
        // Log in
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        // Sign up
        final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        
        // Update display name
        if (_nameController.text.trim().isNotEmpty && userCredential.user != null) {
          await userCredential.user!.updateDisplayName(_nameController.text.trim());
        }
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = _getFriendlyErrorMessage(e.code);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getFriendlyErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'invalid-email':
        return 'The email address is badly formatted.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'This email address is already registered.';
      case 'weak-password':
        return 'The password is too weak (minimum 6 characters).';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'operation-not-allowed':
        return 'Authentication is disabled for this project.';
      case 'invalid-credential':
        return 'Incorrect email or password.';
      default:
        return 'Authentication failed: $errorCode';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Comet Ambient Glowing Space Background
          Positioned.fill(
            child: CustomPaint(
              painter: CometBackgroundPainter(),
            ),
          ),
          
          // Form Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Animated Logo Section
                    const Icon(
                      Icons.blur_circular,
                      size: 72,
                      color: Color(0xFF6366F1),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'COMET COMMITTEE',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Chit Fund Manager & Group Savings',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.6),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 40),
                    
                    // Glassmorphic Card
                    AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: child,
                        );
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF161E31).withOpacity(0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.15),
                              blurRadius: 30,
                              spreadRadius: -5,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(28.0),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isLogin ? 'Welcome Back' : 'Create Account',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _isLogin
                                      ? 'Sign in to access your committees'
                                      : 'Register to start managing chit funds',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                
                                // Error Message Alert
                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFEF4444).withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline,
                                          color: Color(0xFFEF4444),
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: const TextStyle(
                                              color: Color(0xFFFCA5A5),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Name Field (Register Only)
                                if (!_isLogin) ...[
                                  TextFormField(
                                    controller: _nameController,
                                    keyboardType: TextInputType.name,
                                    textInputAction: TextInputAction.next,
                                    style: const TextStyle(color: Colors.white, fontSize: 14),
                                    decoration: _inputDecoration(
                                      label: 'Full Name',
                                      icon: Icons.person_outline,
                                    ),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return 'Please enter your name';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                ],

                                // Email Field
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                  decoration: _inputDecoration(
                                    label: 'Email Address',
                                    icon: Icons.mail_outline,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Please enter your email';
                                    }
                                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) {
                                      return 'Please enter a valid email address';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Password Field
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                  decoration: _inputDecoration(
                                    label: 'Password',
                                    icon: Icons.lock_outline,
                                    suffix: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: Colors.white.withOpacity(0.4),
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your password';
                                    }
                                    if (value.length < 6) {
                                      return 'Password must be at least 6 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 24),
                                
                                // Submit Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF6366F1),
                                          Color(0xFFA855F7),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF6366F1).withOpacity(0.35),
                                          blurRadius: 16,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed: _isLoading ? null : _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                      child: _isLoading
                                          ? const SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Text(
                                              _isLogin ? 'Sign In' : 'Sign Up',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Auth Mode Switcher Link
                    TextButton(
                      onPressed: _isLoading ? null : _toggleAuthMode,
                      child: Text.rich(
                        TextSpan(
                          text: _isLogin
                              ? "Don't have an account? "
                              : "Already have an account? ",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 13,
                          ),
                          children: const [
                            TextSpan(
                              text: 'Create One',
                              style: TextStyle(
                                color: Color(0xFF6366F1),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: Colors.white.withOpacity(0.4),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF6366F1).withOpacity(0.7),
        size: 20,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFF090D16).withOpacity(0.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF6366F1),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFEF4444),
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFEF4444),
          width: 1.5,
        ),
      ),
    );
  }
}

// Custom Painter for a beautiful cosmos background
class CometBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    
    // Draw deep background gradient
    final bgRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final bgGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF090D16),
        const Color(0xFF05070B),
      ],
    );
    paint.shader = bgGradient.createShader(bgRect);
    canvas.drawRect(bgRect, paint);
    paint.shader = null;

    // Draw top-left purple ambient glow
    final glow1Rect = Rect.fromCircle(
      center: Offset(size.width * 0.1, size.height * 0.15),
      radius: size.width * 0.5,
    );
    final glow1Gradient = RadialGradient(
      colors: [
        const Color(0xFFA855F7).withOpacity(0.15),
        const Color(0xFFA855F7).withOpacity(0.0),
      ],
    );
    paint.shader = glow1Gradient.createShader(glow1Rect);
    canvas.drawCircle(Offset(size.width * 0.1, size.height * 0.15), size.width * 0.5, paint);
    
    // Draw bottom-right indigo ambient glow
    final glow2Rect = Rect.fromCircle(
      center: Offset(size.width * 0.9, size.height * 0.8),
      radius: size.width * 0.6,
    );
    final glow2Gradient = RadialGradient(
      colors: [
        const Color(0xFF6366F1).withOpacity(0.12),
        const Color(0xFF6366F1).withOpacity(0.0),
      ],
    );
    paint.shader = glow2Gradient.createShader(glow2Rect);
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.8), size.width * 0.6, paint);
    paint.shader = null;

    // Draw some glowing space particles (Stars)
    final rand = Random(42); // Seed to keep stars consistent
    paint.style = PaintingStyle.fill;
    for (int i = 0; i < 40; i++) {
      final x = rand.nextDouble() * size.width;
      final y = rand.nextDouble() * size.height;
      final opacity = rand.nextDouble() * 0.5 + 0.2;
      final radius = rand.nextDouble() * 1.5 + 0.5;
      
      paint.color = Colors.white.withOpacity(opacity);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
    
    // Draw 2 soft comets
    final cometPaint = Paint()
      ..style = PaintingStyle.fill;
      
    // Comet 1
    final c1Start = Offset(size.width * 0.8, size.height * 0.1);
    final c1End = Offset(size.width * 0.5, size.height * 0.3);
    final c1Gradient = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        const Color(0xFF6366F1).withOpacity(0.3),
        const Color(0xFF6366F1).withOpacity(0.0),
      ],
    );
    cometPaint.shader = c1Gradient.createShader(Rect.fromPoints(c1Start, c1End));
    cometPaint.strokeWidth = 3;
    // Draw a comet tail line
    final path = Path()
      ..moveTo(c1Start.dx, c1Start.dy)
      ..lineTo(c1End.dx, c1End.dy);
    canvas.drawPath(path, Paint()
      ..shader = c1Gradient.createShader(Rect.fromPoints(c1Start, c1End))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0);
    // Draw comet head
    canvas.drawCircle(c1Start, 2.0, Paint()..color = Colors.white.withOpacity(0.8));

    // Comet 2
    final c2Start = Offset(size.width * 0.25, size.height * 0.65);
    final c2End = Offset(size.width * 0.05, size.height * 0.8);
    final c2Gradient = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        const Color(0xFFA855F7).withOpacity(0.25),
        const Color(0xFFA855F7).withOpacity(0.0),
      ],
    );
    canvas.drawPath(
      Path()
        ..moveTo(c2Start.dx, c2Start.dy)
        ..lineTo(c2End.dx, c2End.dy),
      Paint()
        ..shader = c2Gradient.createShader(Rect.fromPoints(c2Start, c2End))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(c2Start, 1.5, Paint()..color = Colors.white.withOpacity(0.7));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


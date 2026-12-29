
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FitnessTrackerApp());
}

class FitnessTrackerApp extends StatelessWidget {
  const FitnessTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fitness Tracker',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF32865A),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F5),
      ),
      home: const FitnessHomePage(),
    );
  }
}

class Workout {
  final String type;
  final int minutes;
  final int calories;
  final String date;

  Workout({
    required this.type,
    required this.minutes,
    required this.calories,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'minutes': minutes,
        'calories': calories,
        'date': date,
      };

  factory Workout.fromJson(Map<String, dynamic> json) {
    return Workout(
      type: json['type'] ?? 'Exercise',
      minutes: json['minutes'] ?? 0,
      calories: json['calories'] ?? 0,
      date: json['date'] ?? '',
    );
  }
}

class FitnessHomePage extends StatefulWidget {
  const FitnessHomePage({super.key});

  @override
  State<FitnessHomePage> createState() => _FitnessHomePageState();
}

class _FitnessHomePageState extends State<FitnessHomePage> {
  static const int stepGoal = 10000;
  static const int waterGoal = 8;

  final List<Workout> _workouts = [];

  int _steps = 6250;
  int _waterGlasses = 5;
  bool _loading = true;

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  List<Workout> get _todayWorkouts =>
      _workouts.where((w) => w.date == _todayKey).toList();

  int get _activeMinutes =>
      _todayWorkouts.fold(0, (sum, w) => sum + w.minutes);

  int get _calories =>
      _todayWorkouts.fold(0, (sum, w) => sum + w.calories);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedWorkouts = prefs.getString('fitness_workouts');
    final savedSteps = prefs.getInt('steps_$_todayKey');
    final savedWater = prefs.getInt('water_$_todayKey');

    if (!mounted) return;

    setState(() {
      if (savedWorkouts != null) {
        final decoded = jsonDecode(savedWorkouts) as List;
        _workouts.addAll(
          decoded.map((item) => Workout.fromJson(item)),
        );
      } else {
        _workouts.addAll([
          Workout(
            type: 'Walking',
            minutes: 20,
            calories: 80,
            date: _todayKey,
          ),
          Workout(
            type: 'Cycling',
            minutes: 15,
            calories: 120,
            date: _todayKey,
          ),
          Workout(
            type: 'Exercise',
            minutes: 10,
            calories: 60,
            date: _todayKey,
          ),
        ]);
      }

      _steps = savedSteps ?? 6250;
      _waterGlasses = savedWater ?? 5;
      _loading = false;
    });

    if (savedWorkouts == null) {
      await _saveData();
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'fitness_workouts',
      jsonEncode(_workouts.map((w) => w.toJson()).toList()),
    );

    await prefs.setInt('steps_$_todayKey', _steps);
    await prefs.setInt('water_$_todayKey', _waterGlasses);
  }

  Future<void> _addWorkout(
    String type,
    int minutes,
    int calories,
  ) async {
    if (!mounted) return;

    setState(() {
      _workouts.insert(
        0,
        Workout(
          type: type,
          minutes: minutes,
          calories: calories,
          date: _todayKey,
        ),
      );
    });

    await _saveData();
  }

  Future<void> _updateSteps(int value) async {
    setState(() {
      _steps = value;
    });
    await _saveData();
  }

  Future<void> _addWater() async {
    if (_waterGlasses >= waterGoal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You have reached your daily water goal!'),
        ),
      );
      return;
    }

    setState(() {
      _waterGlasses++;
    });

    await _saveData();
  }

  // ADD WORKOUT DIALOG
  Future<void> _showWorkoutDialog() async {
    String selectedType = 'Walking';

    final minutesController = TextEditingController();
    final caloriesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Log a workout'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Exercise type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Walking',
                        child: Text('Walking'),
                      ),
                      DropdownMenuItem(
                        value: 'Running',
                        child: Text('Running'),
                      ),
                      DropdownMenuItem(
                        value: 'Cycling',
                        child: Text('Cycling'),
                      ),
                      DropdownMenuItem(
                        value: 'Exercise',
                        child: Text('Exercise'),
                      ),
                      DropdownMenuItem(
                        value: 'Yoga',
                        child: Text('Yoga'),
                      ),
                      DropdownMenuItem(
                        value: 'Swimming',
                        child: Text('Swimming'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedType = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: minutesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Duration (minutes)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null || number <= 0) {
                        return 'Enter minutes greater than zero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: caloriesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Calories burned',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final number = int.tryParse(value ?? '');
                      if (number == null || number < 0) {
                        return 'Enter zero or more calories';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save workout'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      await _addWorkout(
        selectedType,
        int.parse(minutesController.text),
        int.parse(caloriesController.text),
      );
    }

    minutesController.dispose();
    caloriesController.dispose();
  }

  // UPDATE STEPS DIALOG
  Future<void> _showStepsDialog() async {
    final controller = TextEditingController(
      text: _steps.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update today’s steps'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Total steps today',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value >= 0) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (result != null && mounted) {
      await _updateSteps(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_steps / stepGoal).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fitness Tracker',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Your daily activity summary',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          icon: Icons.timer_outlined,
                          title: 'Active Time',
                          value: '$_activeMinutes min',
                          color: const Color(0xFF32865A),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          icon: Icons.local_fire_department_outlined,
                          title: 'Calories',
                          value: '$_calories kcal',
                          color: Colors.deepOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          icon: Icons.water_drop_outlined,
                          title: 'Water',
                          value: '$_waterGlasses glasses',
                          color: Colors.blue,
                          onTap: _addWater,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          icon: Icons.directions_walk,
                          title: 'Steps',
                          value: _steps.toString(),
                          color: const Color(0xFF32865A),
                          onTap: _showStepsDialog,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _sectionTitle('Daily Goal Progress'),
                  const SizedBox(height: 12),
                  _panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Steps Goal: 10,000',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${(progress * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                color: Color(0xFF32865A),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 13,
                            backgroundColor: Colors.grey.shade300,
                            color: const Color(0xFF32865A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(progress * 100).toStringAsFixed(1)}% completed • '
                          '${(_steps >= stepGoal ? 0 : stepGoal - _steps)} steps to go',
                          style: const TextStyle(
                            color: Colors.black54,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _showStepsDialog,
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Update steps'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionTitle('Workout Activities'),
                      TextButton.icon(
                        onPressed: _showWorkoutDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_todayWorkouts.isEmpty)
                    _panel(
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Text(
                            'No workouts logged today. Tap Add to record one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54),
                          ),
                        ),
                      ),
                    )
                  else
                    ..._todayWorkouts.map(_workoutTile),
                  const SizedBox(height: 22),
                  _sectionTitle('Today’s Summary'),
                  const SizedBox(height: 10),
                  _panel(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _smallStat(
                          'Workouts',
                          '${_todayWorkouts.length}',
                        ),
                        _smallStat('Minutes', '$_activeMinutes'),
                        _smallStat('Calories', '$_calories'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tip: Tap the Water card to add a glass. '
                    'Tap Steps or Update steps to enter your step count.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showWorkoutDialog,
        icon: const Icon(Icons.add),
        label: const Text('Log workout'),
        backgroundColor: const Color(0xFF32865A),
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 18,
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 27),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _panel({required Widget child}) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  Widget _workoutTile(Workout workout) {
    final icon = switch (workout.type) {
      'Walking' => Icons.directions_walk,
      'Running' => Icons.directions_run,
      'Cycling' => Icons.directions_bike,
      'Swimming' => Icons.pool,
      'Yoga' => Icons.self_improvement,
      _ => Icons.fitness_center,
    };

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE6F2E9),
          child: Icon(
            icon,
            color: const Color(0xFF32865A),
          ),
        ),
        title: Text(
          workout.type,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${workout.minutes} minutes • ${workout.calories} kcal',
        ),
        trailing: const Icon(
          Icons.check_circle,
          color: Color(0xFF48A66B),
        ),
      ),
    );
  }

  Widget _smallStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    );
  }
}

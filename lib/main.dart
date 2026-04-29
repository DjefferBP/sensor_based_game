import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: const SensorBasedGame());
  }
}

class SensorBasedGame extends StatefulWidget {
  const SensorBasedGame({super.key});
  @override
  State<SensorBasedGame> createState() => _SensorBasedGameState();
}

class _SensorBasedGameState extends State<SensorBasedGame>
    with SingleTickerProviderStateMixin {
  StreamSubscription? _accelSub;
  double _accelX = 0;
  double _accelY = 0;

  Ticker? _ticker;
  Duration _lastElapsed = Duration.zero;

  double ballX = 100;
  double ballY = 100;
  double velX = 0;
  double velY = 0;
  final double ballSize = 50;

  double holeX = 200;
  double holeY = 200;
  final double holeSize = 80;

  double maxWidth = 0;
  double maxHeight = 0;

  final double gravity = 10.0;
  final double friction = 0.92;

  @override
  void initState() {
    super.initState();

    _accelSub = accelerometerEventStream().listen((event) {
      _accelX = event.x;
      _accelY = event.y;
    });

    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sortNewBallAndHoleLocation();
    });
  }

  void _onTick(Duration elapsed) {
    if (_gameWon) return;
    if (maxWidth == 0 || maxHeight == 0) {
      _lastElapsed = elapsed;
      return;
    }

    double ax = _accelX;
    double ay = _accelY;

    if (ax.abs() < 0.1) ax = 0;
    if (ay.abs() < 0.1) ay = 0;

    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    velX = (velX - ax * gravity * dt) * friction;
    velY = (velY + ay * gravity * dt) * friction;

    setState(() {
      ballX = (ballX + velX).clamp(0.0, maxWidth - ballSize);
      ballY = (ballY + velY).clamp(0.0, maxHeight - ballSize);
    });
    if (won()) {
      _gameWon = true;
      velX = 0;
      velY = 0;

      _wins++;

      _showWinDialog();
    }
  }

  ({double x, double y}) generateRandomLocationSpawnBall() {
    Random random = Random();

    ballX = (random.nextDouble() * maxWidth).clamp(0, maxWidth - ballSize);
    ballY = (random.nextDouble() * maxHeight).clamp(0, maxHeight - ballSize);

    return (x: ballX, y: ballY);
  }

  ({double x, double y}) generaetRandomLocationSpawnHole() {
    Random random = Random();

    holeX = (random.nextDouble() * maxWidth).clamp(0, maxWidth - holeSize);
    holeY = (random.nextDouble() * maxHeight).clamp(0, maxHeight - holeSize);

    return (x: holeX, y: holeY);
  }

  void sortNewBallAndHoleLocation() {
    var ballNewLocation = generateRandomLocationSpawnBall();
    var holeNewLocation = generaetRandomLocationSpawnHole();

    while (isOverlapping(ball: ballNewLocation, hole: holeNewLocation) ||
        isNext(ball: ballNewLocation, hole: holeNewLocation)) {
      ballNewLocation = generateRandomLocationSpawnBall();
      holeNewLocation = generaetRandomLocationSpawnHole();
    }

    setState(() {
      ballX = ballNewLocation.x;
      ballY = ballNewLocation.y;

      holeX = holeNewLocation.x;
      holeY = holeNewLocation.y;
    });
  }

  bool isOverlapping({
    required ({double x, double y}) ball,
    required ({double x, double y}) hole,
  }) {
    final dx = ball.x - hole.x;
    final dy = ball.y - hole.y;

    final distance = sqrt(dx * dx + dy * dy);

    return distance < (ballSize + holeSize) / 2;
  }

  bool isNext({
    required ({double x, double y}) ball,
    required ({double x, double y}) hole,
  }) {
    final dx = ball.x - hole.x;
    final dy = ball.y - hole.y;

    final distance = sqrt(dx * dx + dy * dy);

    return distance < 300;
  }

  int _wins = 0;
  bool _gameWon = false;

  @override
  void dispose() {
    _accelSub?.cancel();
    _ticker?.dispose();
    super.dispose();
  }

  bool won() {
    final ballCenterX = ballX + ballSize / 2;
    final ballCenterY = ballY + ballSize / 2;

    final holeCenterX = holeX + holeSize / 2;
    final holeCenterY = holeY + holeSize / 2;

    final dx = ballCenterX - holeCenterX;
    final dy = ballCenterY - holeCenterY;

    final distance = sqrt(dx * dx + dy * dy);

    final ballRadius = ballSize / 2;
    final holeRadius = holeSize / 2;

    return distance < (holeRadius - ballRadius);
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.blue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.celebration, size: 60, color: Colors.white),
                SizedBox(height: 10),
                Text(
                  "VITÓRIA",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "WorldSkills Challenge - Equilíbro",
          style: TextStyle(fontSize: 25, color: Colors.white),
        ),
        backgroundColor: Colors.blueAccent[700],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            // ignore: deprecated_member_use
            color: const Color.fromARGB(255, 110, 110, 110).withOpacity(0.7),
            child: Text(
              "Vitórias: $_wins",
              style: const TextStyle(color: Colors.white, fontSize: 18),
              textAlign: TextAlign.right,
            ),
          ),

          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                maxWidth = constraints.maxWidth;
                maxHeight = constraints.maxHeight;

                return Stack(
                  children: [
                    Container(color: Colors.grey[200]),

                    Positioned(
                      left: holeX,
                      top: holeY,
                      child: Container(
                        width: holeSize,
                        height: holeSize,
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),

                    Positioned(
                      left: ballX,
                      top: ballY,
                      child: Container(
                        width: ballSize,
                        height: ballSize,
                        decoration: const BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(
              bottom: 26,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: ElevatedButton(
              onPressed: () {
                if (_gameWon) {
                  setState(() {
                    _gameWon = false;
                    velX = 0;
                    velY = 0;
                  });

                  sortNewBallAndHoleLocation();
                } else {
                  sortNewBallAndHoleLocation();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.lightBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(),
              ),
              child: Text(_gameWon ? "Próxima partida" : "Reiniciar"),
            ),
          ),
        ],
      ),
    );
  }
}

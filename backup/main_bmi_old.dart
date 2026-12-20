import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BmiScreen(),
    );
  }
}

class BmiScreen extends StatefulWidget {
  const BmiScreen({super.key});

  @override
  State<BmiScreen> createState() => _BmiScreenState();
}

class _BmiScreenState extends State<BmiScreen> {
  final weightController = TextEditingController();
  final heightController = TextEditingController();

  double? bmi;
  String result = '';

  void calculateBMI() {
    var height = double.parse(heightController.text);
    double weight = double.parse(weightController.text);

    double heightInMeters = height / 100;

    setState(() {
      bmi = weight / (heightInMeters * heightInMeters);

      if (bmi! < 18.5) {
        result = 'Underweight';
      } else if (bmi! < 25) {
        result = 'Normal';
      } else if (bmi! < 30) {
        result = 'Overweight';
      } else {
        result = 'Obese';
      }
    });
  }

  void reset() {
    setState(() {
      weightController.clear();
      heightController.clear();

      bmi = null;
      result = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BMI Calculator')),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const Icon(Icons.accessibility_new, size: 70, color: Colors.blue),

            const SizedBox(height: 30),

            TextField(
              controller: weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Weight',
                suffixText: 'kg',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: heightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Height',
                suffixText: 'cm',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: calculateBMI,
                    child: const Text('Calculate'),
                  ),
                ),

                const SizedBox(width: 15),

                Expanded(
                  child: OutlinedButton(
                    onPressed: reset,
                    child: const Text('Reset'),
                  ),
                ),
              ],
            ),

            if (bmi != null)
              Column(
                children: [
                  const SizedBox(height: 30),

                  const Text('Your BMI'),

                  Text(
                    bmi!.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  Text(
                    result,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/widgets.dart';

class Counter extends StatelessWidget{
  final int count;
  final String label;

  const Counter({super.key, required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if(width >= 600){
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${count.toString()} Purchases',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 16),
          Text(label),
        ],
      );
    } 
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${count.toString()} Purchases',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label),
      ],
    );
  }
}
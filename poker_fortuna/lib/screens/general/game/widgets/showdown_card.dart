import 'package:flutter/material.dart';

class ShowdownCard extends StatelessWidget{
  const ShowdownCard({super.key});


  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.green[800],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
      ),
      elevation: 4.0,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Text('SHOWDOWN')
      ),
    );
  }
}
import 'package:final_project/switches.dart';
import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';


void main() {
  Flame.device.fullScreen();
  Flame.device.setLandscape();

  
  Switches game = Switches();
  runApp(GameWidget(game: kDebugMode ? Switches() : game));
}



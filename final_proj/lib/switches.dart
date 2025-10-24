

import 'dart:async';

import 'package:final_project/levels.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';

class Switches extends FlameGame {

  late final CameraComponent cam;

  final world = Levels();

  @override
  FutureOr<void> onLoad(){

    

    // await images.loadAllImages();

    cam = CameraComponent.withFixedResolution(
      world: world,
      width: 640,
      height: 360
    );

    cam.viewfinder.anchor = Anchor.topLeft;

    addAll([cam, world]);

    return super.onLoad();


  }
}


import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

class Switches extends FlameGame {

  late final CameraComponent cam;

  @override
  FutureOr<void> onLoad() async{

    await images.loadAllImages();

    cam = CameraComponent.withFixedResolution(
      width: 640,
      height: 360
    );

    addAll([cam]);

    return super.onLoad();


  }
}
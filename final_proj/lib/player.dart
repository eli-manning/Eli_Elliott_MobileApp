import 'dart:async';

import 'package:final_project/switches.dart';
import 'package:flame/components.dart';

enum PlayerState {idle, running}

class Player extends SpriteAnimationGroupComponent with HasGameReference<Switches>{
  late final SpriteAnimation idleAnimation;
  final double stepTime = 0.05;

  @override
  FutureOr<void> onLoad() {
    _loadAllAnimations();
    return super.onLoad();
  }
  
  void _loadAllAnimations() {
    idleAnimation = SpriteAnimation.fromFrameData(
      game.images.fromCache('Main Characters/Pink Man/Idle (32x32).png'), 
      SpriteAnimationData.sequenced(
        amount: 11, 
        stepTime: stepTime, 
        textureSize: Vector2.all(32),
      ),
    );

    animations = {
      PlayerState.idle: idleAnimation
    };

    current = PlayerState.idle;
  }
}
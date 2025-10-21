import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meals/data/dummy_data.dart';
import 'package:meals/models/meal.dart';

class MealsNotifier extends StateNotifier<List<Meal>> {
  MealsNotifier() : super(dummyMeals);

  void addMeal(Meal meal) {
    state = [...state, meal];
  }
}

final mealsProvider = StateNotifierProvider<MealsNotifier, List<Meal>>(
  (ref) => MealsNotifier(),
);

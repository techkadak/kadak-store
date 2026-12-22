import 'package:flutter/material.dart';

/// Saare animation timings/curves ek jagah — Rohit ki exact timeline.
/// Start times absolute offsets hain, sequential delay nahi.
abstract final class AnimationConfig {
  static const splashDuration = Duration(milliseconds: 3500);
  static const welcomeDuration = Duration(milliseconds: 1600);
  static const pageTransition = Duration(milliseconds: 450);
  static const onboardingContent = Duration(milliseconds: 750);
  static const rankingIllustration = Duration(milliseconds: 1200);
  static const downloadIllustration = Duration(milliseconds: 2000);
  static const socialDuration = Duration(milliseconds: 900);
  static const homeTransition = Duration(milliseconds: 650);
  static const dialogEntrance = Duration(milliseconds: 300);
  static const dialogExit = Duration(milliseconds: 200);
  static const sheetEntrance = Duration(milliseconds: 350);
  static const sheetExit = Duration(milliseconds: 250);
  static const buttonPress = Duration(milliseconds: 120);
  static const buttonRelease = Duration(milliseconds: 180);
  static const cardTap = Duration(milliseconds: 180);
  static const pageIndicator = Duration(milliseconds: 250);
  static const themeTransition = Duration(milliseconds: 400);
  static const heroCarousel = Duration(milliseconds: 450);
  static const navSelection = Duration(milliseconds: 250);

  static const entranceCurve = Curves.easeOutCubic;
  static const exitCurve = Curves.easeInCubic;
  static const transitionCurve = Curves.easeInOutCubic;
}

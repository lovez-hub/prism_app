import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show ThemeMode;

import 'generation_options.dart';

class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = ThemeMode.light,
    this.hapticsEnabled = true,
    this.saveToHistory = true,
    this.rememberLastOptions = true,
    this.lastOptions = const GenerationOptions(),
  });

  final ThemeMode themeMode;
  final bool hapticsEnabled;

  /// When off, generations are shown but never written to the library.
  final bool saveToHistory;

  /// When on, the composer opens with whatever was used last time.
  final bool rememberLastOptions;

  final GenerationOptions lastOptions;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? hapticsEnabled,
    bool? saveToHistory,
    bool? rememberLastOptions,
    GenerationOptions? lastOptions,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    saveToHistory: saveToHistory ?? this.saveToHistory,
    rememberLastOptions: rememberLastOptions ?? this.rememberLastOptions,
    lastOptions: lastOptions ?? this.lastOptions,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'hapticsEnabled': hapticsEnabled,
    'saveToHistory': saveToHistory,
    'rememberLastOptions': rememberLastOptions,
    'lastOptions': lastOptions.toJson(),
  };

  static AppSettings fromJson(Map<String, dynamic> json) {
    // 'system' was a valid choice before Light/Dark became the only options
    // — a device still holding that old value falls back to light rather
    // than crashing or resolving to an option the UI no longer offers.
    var mode = ThemeMode.light;
    for (final value in [ThemeMode.light, ThemeMode.dark]) {
      if (value.name == json['themeMode']) mode = value;
    }
    return AppSettings(
      themeMode: mode,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      saveToHistory: json['saveToHistory'] as bool? ?? true,
      rememberLastOptions: json['rememberLastOptions'] as bool? ?? true,
      lastOptions: json['lastOptions'] == null
          ? const GenerationOptions()
          : GenerationOptions.fromJson(
              Map<String, dynamic>.from(json['lastOptions'] as Map),
            ),
    );
  }

  @override
  List<Object?> get props => [
    themeMode,
    hapticsEnabled,
    saveToHistory,
    rememberLastOptions,
    lastOptions,
  ];
}

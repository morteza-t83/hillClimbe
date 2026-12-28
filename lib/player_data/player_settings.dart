enum GameLanguage {
  persian('fa'),
  english('en');

  const GameLanguage(this.code);

  final String code;
}

class PlayerSettings {
  PlayerSettings({
    required double musicVolume,
    required double soundEffectsVolume,
    required this.isMuted,
    required this.language,
  }) : musicVolume = _checkVolume(musicVolume, 'musicVolume'),
       soundEffectsVolume = _checkVolume(
         soundEffectsVolume,
         'soundEffectsVolume',
       );

  factory PlayerSettings.fromJson(Map<String, Object?> json) {
    try {
      return PlayerSettings(
        musicVolume: (json['musicVolume'] as num).toDouble(),
        soundEffectsVolume: (json['soundEffectsVolume'] as num).toDouble(),
        isMuted: json['isMuted'] as bool,
        language: GameLanguage.values.firstWhere(
          (language) => language.code == json['language'],
          orElse: () => throw const FormatException('Unknown game language'),
        ),
      );
    } on TypeError {
      throw const FormatException('Invalid player settings fields');
    } on RangeError {
      throw const FormatException('Volume must be between 0 and 1');
    }
  }

  final double musicVolume;
  final double soundEffectsVolume;
  final bool isMuted;
  final GameLanguage language;

  Map<String, Object?> toJson() => {
    'musicVolume': musicVolume,
    'soundEffectsVolume': soundEffectsVolume,
    'isMuted': isMuted,
    'language': language.code,
  };

  static double _checkVolume(double volume, String name) {
    if (!(volume >= 0 && volume <= 1)) {
      throw RangeError.range(volume, 0, 1, name);
    }
    return volume;
  }
}

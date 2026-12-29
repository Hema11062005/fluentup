class AppStrings {
  static const Map<String, String> learningLanguages = {
    'ta': 'Tamil',
    'hi': 'Hindi',
    'te': 'Telugu',
    'ml': 'Malayalam',
    'kn': 'Kannada',
  };

  static const Map<String, Map<String, String>> learningContent = {
    'ta': {
      'confident_meaning': 'தன்னம்பிக்கையுடன்',
      'confident_explanation':
          'ஒரு செயலைச் சிறப்பாகச் செய்ய முடியும் என்ற நம்பிக்கை இருப்பது.',
      'confident_translation':
          'எனது நேர்காணலைப் பற்றி எனக்கு தன்னம்பிக்கை உள்ளது.',
    },
    'hi': {
      'confident_meaning': 'आत्मविश्वासी',
      'confident_explanation': 'खुद पर और अपनी क्षमताओं पर भरोसा होना।',
      'confident_translation': 'मुझे अपने इंटरव्यू को लेकर आत्मविश्वास है।',
    },
    'te': {
      'confident_meaning': 'ఆత్మవిశ్వాసంతో',
      'confident_explanation': 'ఒక పనిని బాగా చేయగలననే నమ్మకం కలిగి ఉండటం.',
      'confident_translation': 'నా ఇంటర్వ్యూ గురించి నాకు ఆత్మవిశ్వాసం ఉంది.',
    },
    'ml': {
      'confident_meaning': 'ആത്മവിശ്വാസത്തോടെ',
      'confident_explanation': 'ഒരു കാര്യം നന്നായി ചെയ്യാൻ കഴിയുമെന്ന ഉറപ്പ്.',
      'confident_translation':
          'എന്റെ അഭിമുഖത്തെക്കുറിച്ച് എനിക്ക് ആത്മവിശ്വാസമുണ്ട്.',
    },
    'kn': {
      'confident_meaning': 'ಆತ್ಮವಿಶ್ವಾಸದಿಂದ',
      'confident_explanation': 'ಒಂದು ಕೆಲಸವನ್ನು ಚೆನ್ನಾಗಿ ಮಾಡಬಲ್ಲೆ ಎಂಬ ನಂಬಿಕೆ.',
      'confident_translation': 'ನನ್ನ ಸಂದರ್ಶನದ ಬಗ್ಗೆ ನನಗೆ ಆತ್ಮವಿಶ್ವಾಸವಿದೆ.',
    },
  };

  static String getLearningLanguage(String languageCode) {
    return learningLanguages[languageCode] ?? 'English';
  }

  static String getExplanation(String languageCode, String key) {
    return learningContent[languageCode]?[key] ??
        learningContent['ta']![key] ??
        key;
  }
}

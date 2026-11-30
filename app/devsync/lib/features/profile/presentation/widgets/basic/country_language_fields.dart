import 'package:devsync/core/theme/app_colors.dart';
import 'package:devsync/core/theme/app_styles.dart';
import 'package:devsync/features/profile/presentation/cubit/profile_controller.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_field_decoration.dart';
import 'package:devsync/features/profile/presentation/widgets/profile_section_label.dart';
import 'package:flutter/material.dart';

// Crisp rounded country flag widget with automatic globe fallback.
class CountryFlagIcon extends StatelessWidget {
  const CountryFlagIcon({
    super.key,
    required this.country,
    this.width = 18,
    this.height = 13,
  });

  final String country;
  final double width;
  final double height;

  static const _isoCodes = <String, String>{
    'egypt': 'eg',
    'saudi arabia': 'sa',
    'united arab emirates': 'ae',
    'uae': 'ae',
    'jordan': 'jo',
    'kuwait': 'kw',
    'qatar': 'qa',
    'morocco': 'ma',
    'tunisia': 'tn',
    'lebanon': 'lb',
    'palestine': 'ps',
    'iraq': 'iq',
    'bahrain': 'bh',
    'oman': 'om',
    'united states': 'us',
    'usa': 'us',
    'united kingdom': 'gb',
    'uk': 'gb',
    'germany': 'de',
    'canada': 'ca',
    'france': 'fr',
    'india': 'in',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final code = _isoCodes[country.trim().toLowerCase()];
    if (code == null) {
      return Icon(
        Icons.public_rounded,
        size: height + 1,
        color: c.textSecondary,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(2.5),
      child: Image.network(
        'https://flagcdn.com/w40/$code.png',
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.public_rounded,
          size: height + 1,
          color: c.textSecondary,
        ),
      ),
    );
  }
}

// Reusable Country & Native Language pickers for Basic Info and Edit Profile.
class CountryLanguageFields extends StatelessWidget {
  const CountryLanguageFields({
    super.key,
    required this.profile,
    this.showIcons = false,
  });

  final ProfileController profile;
  final bool showIcons;

  static const countries = [
    'Egypt',
    'Saudi Arabia',
    'United Arab Emirates',
    'Jordan',
    'Kuwait',
    'Qatar',
    'Morocco',
    'Tunisia',
    'Lebanon',
    'Palestine',
    'Iraq',
    'Bahrain',
    'Oman',
    'United States',
    'United Kingdom',
    'Germany',
    'Canada',
    'France',
    'India',
    'Other',
  ];

  static const nativeLanguages = [
    'Arabic',
    'English',
    'French',
    'German',
    'Spanish',
    'Turkish',
    'Hindi',
    'Urdu',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selectedCountry = countries.contains(profile.country)
        ? profile.country
        : null;
    final selectedLang = nativeLanguages.contains(profile.nativeLanguage)
        ? profile.nativeLanguage
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSectionLabel(
          'Country',
          icon: showIcons ? Icons.public_rounded : null,
        ),
        DropdownButtonFormField<String>(
          initialValue: selectedCountry,
          isExpanded: true,
          dropdownColor: c.backgroundPrimary,
          style: AppStyles.inputText(context),
          hint: Text(
            'Select your country',
            style: AppStyles.body13Secondary(context),
          ),
          decoration: profileFieldDecoration(context),
          items: [
            for (final item in countries)
              DropdownMenuItem(
                value: item,
                child: Row(
                  children: [
                    CountryFlagIcon(country: item),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (v) => profile.setBasic(countryValue: v ?? ''),
        ),
        ProfileSectionLabel(
          'Native language',
          icon: showIcons ? Icons.translate_rounded : null,
        ),
        DropdownButtonFormField<String>(
          initialValue: selectedLang,
          isExpanded: true,
          dropdownColor: c.backgroundPrimary,
          style: AppStyles.inputText(context),
          hint: Text(
            'Select your native language',
            style: AppStyles.body13Secondary(context),
          ),
          decoration: profileFieldDecoration(context),
          items: [
            for (final item in nativeLanguages)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: (v) => profile.setBasic(nativeLang: v ?? ''),
        ),
      ],
    );
  }
}

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

// Result of validating a CV PDF or external profile URL.
class ValidationResult {
  const ValidationResult.ok([this.message]) : isValid = true;
  const ValidationResult.fail(this.message) : isValid = false;

  final bool isValid;
  final String? message;
}

// Validates uploaded CV PDFs and verifies external social/portfolio links against spam.
class CredentialValidator {
  CredentialValidator._();

  static const _cvKeywords = [
    'experience',
    'education',
    'skills',
    'projects',
    'summary',
    'objective',
    'resume',
    'curriculum vitae',
    'university',
    'bachelor',
    'graduation',
    'intern',
    'developer',
    'engineer',
    'designer',
    'github',
    'linkedin',
    'portfolio',
    'certifications',
    'languages',
    'work history',
    'technical',
    'الخبرات',
    'التعليم',
    'المهارات',
    'المشاريع',
    'السيرة الذاتية',
  ];

  static final _emailRegex = RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}');

  // Verify the PDF has valid magic bytes, readable text, and real CV/resume sections.
  static ValidationResult validateCvPdf(Uint8List bytes, String fileName) {
    if (!fileName.toLowerCase().endsWith('.pdf')) {
      return const ValidationResult.fail('Please upload a PDF file (.pdf).');
    }
    if (bytes.length < 5 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46) {
      return const ValidationResult.fail(
        'Invalid PDF file. Please upload a real PDF document.',
      );
    }

    try {
      final document = PdfDocument(inputBytes: bytes);
      final extracted = PdfTextExtractor(document).extractText().trim();
      final pageCount = document.pages.count;
      document.dispose();

      if (pageCount == 0 || extracted.length < 40) {
        return const ValidationResult.fail(
          'This PDF has no readable text. Please upload a text-based CV (not a blank or scanned image).',
        );
      }

      if (pageCount > 8) {
        return ValidationResult.fail(
          'This PDF has $pageCount pages. A CV should typically be 1–5 pages.',
        );
      }

      final lower = extracted.toLowerCase();
      var hits = 0;
      for (final kw in _cvKeywords) {
        if (lower.contains(kw)) hits++;
      }
      if (_emailRegex.hasMatch(extracted)) hits++;

      if (hits < 2) {
        return const ValidationResult.fail(
          "This PDF doesn't look like a CV/Resume. Include sections like Education, Experience, Skills, or Projects.",
        );
      }
      return const ValidationResult.ok('CV verified');
    } catch (_) {
      return const ValidationResult.fail(
        'Could not read this PDF. Please export a clean PDF copy of your CV.',
      );
    }
  }

  // Validate syntax & domain rules for LinkedIn or Portfolio links.
  static ValidationResult validateLinkFormat(
    String raw, {
    required bool isLinkedIn,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return isLinkedIn
          ? const ValidationResult.fail('LinkedIn profile link is required.')
          : const ValidationResult.ok();
    }

    final normalized =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasAuthority || !uri.host.contains('.')) {
      return const ValidationResult.fail('Enter a valid URL (e.g. https://...).');
    }

    final host = uri.host.toLowerCase();
    if (host == 'example.com' || host == 'localhost' || host == 'test.com') {
      return const ValidationResult.fail('Please enter your real profile URL.');
    }

    if (isLinkedIn) {
      final isLiHost = host == 'linkedin.com' || host.endsWith('.linkedin.com');
      final path = uri.path.toLowerCase();
      if (!isLiHost || !path.startsWith('/in/') || path.length < 7) {
        return const ValidationResult.fail(
          'Enter a valid LinkedIn URL (e.g. https://linkedin.com/in/username).',
        );
      }
    }

    return const ValidationResult.ok();
  }

  // Perform a live HTTP reachability check to confirm the URL is real and not a 404/spam link.
  static Future<ValidationResult> verifyLinkReachable(
    String raw, {
    required bool isLinkedIn,
  }) async {
    final format = validateLinkFormat(raw, isLinkedIn: isLinkedIn);
    if (!format.isValid) return format;

    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const ValidationResult.ok();
    final url =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : 'https://$trimmed';

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          followRedirects: true,
          validateStatus: (_) => true,
        ),
      );
      final res = await dio.head<dynamic>(url);
      final code = res.statusCode ?? 0;
      // LinkedIn commonly responds with 999 to automated HEAD requests when the profile exists.
      if ((code >= 200 && code < 400) || (isLinkedIn && code == 999)) {
        return const ValidationResult.ok('Link verified');
      }
      if (code == 404) {
        return ValidationResult.fail(
          isLinkedIn
              ? 'LinkedIn profile not found (404). Please check your username.'
              : 'Website returned 404 Not Found. Please check the URL.',
        );
      }
      return const ValidationResult.ok('Link format valid');
    } catch (_) {
      return const ValidationResult.fail(
        'Could not reach this link. Please make sure the URL is real and active.',
      );
    }
  }
}

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// API
// ---------------------------------------------------------------------------
/// Base URL for the Smart Riyal FastAPI backend.
/// Change this single constant to point at staging / production.
const String kApiBase = 'http://192.168.110.115:8000';

// ---------------------------------------------------------------------------
// Brand
// ---------------------------------------------------------------------------
/// Qatar dark-red — primary brand colour.
const Color kBrand = Color(0xFF8D1B3D);

/// Soft pink accent (used for "Riyal" wordmark and highlights).
const Color kAccentPink = Color(0xFFFFA0B9);

/// Gold accent (scan / receipts accent).
const Color kAccentGold = Color(0xFFF0B429);

/// Green accent (growth / savings).
const Color kAccentGreen = Color(0xFF22C55E);

/// Dark background.
const Color kBgDark = Color(0xFF0F0A0C);

/// Light background.
const Color kBgLight = Color(0xFFF8F5F6);

/// Card background in dark mode.
const Color kCardDark = Color(0xFF1C1014);

// ---------------------------------------------------------------------------
// App meta
// ---------------------------------------------------------------------------
const String kAppName = 'Smart Riyal';
const String kAppTagline = "Qatar's AI Budget App 🇶🇦";
const String kAppVersion = '1.0.0';

// ---------------------------------------------------------------------------
// Dimensions
// ---------------------------------------------------------------------------
const double kRadiusCard = 16.0;
const double kRadiusSheet = 28.0;
const double kRadiusButton = 12.0;
const double kPaddingPage = 24.0;

// ---------------------------------------------------------------------------
// Secure-storage keys (keep in one place — never log these)
// ---------------------------------------------------------------------------
const String kKeyToken = 'sr_token';
const String kKeyUserId = 'sr_user_id';
const String kKeyEncryptionKey = 'sr_enc_key';
const String kKeyPhone = 'sr_phone';

// ---------------------------------------------------------------------------
// Shared-preferences keys
// ---------------------------------------------------------------------------
const String kPrefOnboardingDone = 'onboarding_done';

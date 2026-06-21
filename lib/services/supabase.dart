// Ported from src/lib/supabase.ts
// Supabase client. Credentials default to the project's publishable key
// (safe to embed in client apps — RLS protects data) and can be overridden
// at build time with: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://rehltxufoqbqqyrewlbq.supabase.co',
);

const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_N_RucQhXXzxAgiBJcJWRCQ_PKgqbA7X',
);

/// Deep link the email-confirmation flow returns to. Must be in Supabase's
/// Auth → URL Configuration → Redirect URLs allowlist, and registered as a
/// native URL scheme (iOS CFBundleURLTypes / Android intent-filter).
const kAuthRedirect = 'sba://login-callback';

Future<void> initSupabase() async {
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
}

/// Shorthand for the global client (mirrors the `supabase` export in RN).
SupabaseClient get supabase => Supabase.instance.client;

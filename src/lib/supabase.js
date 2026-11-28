import { createClient } from '@supabase/supabase-js';

const url = import.meta.env.VITE_SUPABASE_URL;
const anonKey = import.meta.env.VITE_SUPABASE_ANON_KEY;

// The publishable/anon key is public by design; all access control lives in
// Postgres RLS policies (see supabase/migrations).
export const supabase = url && anonKey ? createClient(url, anonKey) : null;

export const hasBackend = Boolean(supabase);

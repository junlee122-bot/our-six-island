// Stands where hohyeon-auth and hohyeon-api stood (Supabase Edge Functions). It touches no table and no account.
import { closed } from '../closed.js';
Deno.serve(closed);

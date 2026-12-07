import { createClient, type SupabaseClient } from '@supabase/supabase-js';

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

export const isSupabaseConfigured = Boolean(url && key);
export const supabaseConfigError =
  'Configuração do Supabase ausente. Defina NEXT_PUBLIC_SUPABASE_URL e NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY no ambiente de deploy.';

let client: SupabaseClient | null = null;

function getClient(): SupabaseClient {
  if (!url || !key) {
    throw new Error(supabaseConfigError);
  }
  client ??= createClient(url, key, {
    auth: {
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: true,
    },
  });
  return client;
}

// A criação é preguiçosa para o `next build` conseguir pré-renderizar as
// páginas sem variáveis de ambiente. No navegador, qualquer uso sem
// configuração continua falhando com uma mensagem explícita; as telas também
// verificam `isSupabaseConfigured` antes de chamar o cliente.
export const supabase = new Proxy({} as SupabaseClient, {
  get(_target, property) {
    const currentClient = getClient();
    const value = Reflect.get(currentClient, property, currentClient);
    return typeof value === 'function' ? value.bind(currentClient) : value;
  },
});

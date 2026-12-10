// =====================================================================
//  CONFIGURAÇÃO — copie este arquivo para config.js e preencha.
//  Deixe SUPABASE_URL vazio para abrir em MODO DEMONSTRAÇÃO
//  (perfis fictícios, tudo salvo só no seu navegador).
// =====================================================================
window.MISSAO_CONFIG = {
  // Supabase → Project Settings → API
  // (para voltar ao modo demonstração, apague os dois valores abaixo)
  SUPABASE_URL: "",
  // chave "anon public": pode ficar pública, o banco é protegido por RLS
  SUPABASE_ANON_KEY: "",

  // "email"   → conta com e-mail e senha (grátis); o @ é digitado e aparece como "não verificado"
  // "x"       → botão "Entrar com o X": o @ é verificado pelo X (o X cobra por uso da API)
  // "anonimo" → sem login nenhum: a conta fica presa ao navegador
  AUTH_MODE: "email",

  // Com AUTH_MODE "x": mostra também um link "Entrar sem o X" (o @ fica como "não verificado").
  // Mude para false para exigir o login com o X de todo mundo.
  ALLOW_ANON: true,

  // Nome do provedor no Supabase: "x" (OAuth 2.0, apps novos do X) ou "twitter" (OAuth 1.0a, apps antigos)
  X_PROVIDER: "x",

  // Contato do responsável, mostrado na Política de privacidade (ex.: "@seuperfil no X" ou um e-mail)
  CONTATO: "",

  // Sugestões que aparecem no campo "Porta-voz favorito" (a pessoa também pode digitar outro nome).
  // Revise e complete esta lista com os porta-vozes do partido.
  PORTA_VOZES: [
    "Renan Santos",
  ],
};

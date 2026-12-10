# Missionários — como colocar no ar (de graça)

App de encontros para apoiadores da Missão: até 3 fotos (mínimo 1), idade, bio, filiação,
porta-voz favorito, deslizar para curtir, filtros de idade/sexo, match e chat só de texto.
Login por e-mail e senha (ou, opcionalmente, com o X).

```
missionarios/
├─ index.html          ← o app inteiro
├─ config.example.js   ← copie para config.js: o ÚNICO arquivo que você edita
├─ supabase/schema.sql ← banco de dados + regras de segurança
└─ LEIA-ME.md
```

## Situação atual (09/12/2026)

- Site: https://missionarios-app.netlify.app (Netlify, projeto `missionarios-app`)
- Banco: Supabase, projeto `missionarios`
- Login: **e-mail e senha** (`AUTH_MODE: "email"`), sem confirmação por e-mail. O @ do X é digitado
  pela pessoa e aparece como "não verificado". O login pelo X foi deixado de lado porque a API do X
  cobra por uso.
- E-mails (só "esqueci minha senha"): Supabase → SMTP próprio pelo **Brevo** grátis (300/dia),
  remetente "Missionários" <missionariospartido@gmail.com>, verificado no Brevo. O texto do e-mail
  fica em Supabase → Authentication → Emails → Reset password. Registro de envios: Brevo → Logs.
- Para publicar uma mudança: no Netlify, abra o projeto → **Deploys** e arraste a pasta `missionarios`.

## 0. Ver funcionando agora (modo demonstração)

Com `SUPABASE_URL` vazio no `config.js`, o app abre em **modo demonstração**: perfis
fictícios, matches automáticos e respostas de mentira no chat. Tudo fica salvo só no seu
navegador. É só abrir o `index.html`.

## Como fica online (visão geral)

| Peça | Serviço gratuito | O que faz |
|---|---|---|
| Site | **Netlify**, **Cloudflare Pages** ou **GitHub Pages** | Hospeda os arquivos e te dá um link para pôr no X |
| Banco, fotos, chat em tempo real e login | **Supabase** (plano Free) | Guarda perfis, curtidas, matches, mensagens e fotos |
| Identidade | **Login com o X** (pelo Supabase) | Garante que o @ é mesmo da pessoa. Ninguém digita e-mail |

## 1. Criar o banco no Supabase

1. Crie uma conta em supabase.com → **New project** (região: São Paulo).
2. Menu **SQL Editor** → **New query** → cole todo o `supabase/schema.sql` → **Run**.
3. Menu **Project Settings → API**: copie a **Project URL** e a chave **anon public**.
4. Cole as duas no `config.js` (`SUPABASE_URL` e `SUPABASE_ANON_KEY`).
   A chave *anon* pode ficar pública: quem protege os dados são as regras (RLS) do SQL.

## 2. Ativar o "Entrar com o X"

1. Entre em developer.x.com com a conta do X que vai "assinar" o app e crie um **Project + App**.
2. No App → **User authentication settings** → **Set up**:
   - Permissões: **Read**
   - Tipo: **Web App**
   - **Callback URI**: `https://SEU-PROJETO.supabase.co/auth/v1/callback`
   - **Website URL**: o link do seu site (passo 3; dá para editar depois)
3. Em **Keys and tokens**, copie a **API Key** e o **API Key Secret** (consumer keys).
4. No Supabase: **Authentication → Sign In / Providers → Twitter** → ative e cole as chaves.
   - Se o Supabase reclamar de e-mail, ative a opção **"Allow users without an email"**
     (ou, no X, marque "Request email from users"). A pessoa **não digita** e-mail em nenhum caso.
   - Se você preferir o provedor **"X / Twitter (OAuth 2.0)"**, use o *Client ID/Secret* do X
     e troque `X_PROVIDER` para `"x"` no `config.js`.
5. **Authentication → URL Configuration**: em **Site URL** e **Redirect URLs** coloque o link
   do seu site (ex.: `https://missionarios.netlify.app`).

> ⚠️ As regras e preços da API do X mudam com frequência. O login em si costuma funcionar no
> acesso gratuito, mas confira no portal. **Plano B:** em `config.js` troque `AUTH_MODE` para
> `"anonimo"` e ative **Authentication → Sign In / Providers → Allow anonymous sign-ins** no
> Supabase. Aí ninguém faz login: a pessoa digita o próprio @ e ele aparece marcado como
> **"não verificado"** (qualquer um poderia se passar por outra pessoa, e se limpar o
> navegador perde a conta).

## 3. Publicar o site

**Mais fácil — Netlify Drop:** entre em app.netlify.com/drop e arraste a pasta `missionarios`.
Pronto, sai um link `https://algo.netlify.app` (dá para trocar o nome em *Site settings*).

Alternativas: Cloudflare Pages (upload direto da pasta) ou GitHub Pages (repositório público
com os arquivos → Settings → Pages).

Depois de ter o link, volte e coloque-o no **Website URL** do X e na **URL Configuration** do Supabase.

## 4. Moderação

- Denúncias chegam na tabela **reports** (Supabase → Table Editor).
- Para banir alguém: **Authentication → Users** → apague o usuário (perfil, matches e mensagens vão junto).
- O chat aceita só texto (até 1000 caracteres). Colar/arrastar imagem é bloqueado.

## Limites do plano grátis (Supabase Free)

- 500 MB de banco e 1 GB de fotos (o app comprime cada foto para ~150 KB → dá para ~6 mil fotos).
- 200 conexões simultâneas no chat em tempo real.
- **O projeto pausa após 7 dias sem nenhum acesso.** É só reativar no painel.

## Cuidados importantes

- **LGPD:** filiação partidária e opinião política são *dados pessoais sensíveis*. Por isso o
  cadastro pede consentimento explícito e a pessoa pode excluir a conta a qualquer momento.
  Não exporte nem compartilhe esses dados.
- **Só maiores de 18:** a data de nascimento é exigida e validada também no banco.
- **Nome e marca do partido:** o app se apresenta como projeto independente de apoiadores. Não use
  o logo oficial sem autorização.
- **Número de filiação:** é digitado pela própria pessoa e não é conferido com o TSE nem com o partido.

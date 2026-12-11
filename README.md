# Missionários

Site de encontros feito por apoiadores do Partido Missão. Projeto independente, sem vínculo oficial com o partido.

- Perfil com 1 a 3 fotos, idade, bio, @ do X, filiação e porta-voz favorito
- Deslizar para curtir ou passar, filtros de idade e sexo
- Match e chat só de texto, em tempo real
- Funciona no computador e no celular

## Arquivos

```
index.html            o site inteiro (HTML, CSS e JavaScript), sem etapa de build
privacidade.html      política de privacidade (LGPD)
config.example.js     modelo de configuração: copie para config.js e preencha
supabase/schema.sql   banco de dados, regras de segurança (RLS) e funções
```

- **Banco, login, fotos e chat:** [Supabase](https://supabase.com) (Postgres com Row Level Security)
- **Hospedagem:** qualquer hospedagem de arquivos estáticos (Netlify, Cloudflare Pages, GitHub Pages)

## Testar agora (modo demonstração)

Copie `config.example.js` para `config.js` e abra o `index.html` no navegador. Com o `SUPABASE_URL` vazio, o site abre em **modo demonstração**: perfis fictícios, matches automáticos e respostas de mentira no chat, tudo salvo só no seu navegador.

## Colocar no ar

### 1. Banco no Supabase

1. Crie uma conta em supabase.com → **New project** (região: São Paulo).
2. **SQL Editor** → **New query** → cole todo o `supabase/schema.sql` → **Run**.
3. **Project Settings → API**: copie a **Project URL** e a chave **anon public**.
4. Cole as duas no `config.js` (`SUPABASE_URL` e `SUPABASE_ANON_KEY`). A chave *anon* pode ficar pública: quem protege os dados são as regras (RLS) do SQL.
5. **Authentication → URL Configuration**: em **Site URL** e **Redirect URLs**, coloque o link do seu site.

### 2. Escolher o login (`AUTH_MODE` no `config.js`)

- **`"email"`** (padrão, grátis): e-mail e senha. O @ do X é digitado pela pessoa e aparece como "não verificado". Para o "esqueci minha senha" funcionar bem, configure um SMTP próprio em **Authentication → Emails** (o Brevo grátis dá 300 e-mails por dia).
- **`"x"`**: botão "Entrar com o X", que confirma o @. Crie um app em developer.x.com (tipo **Web App**, permissão **Read**, callback `https://SEU-PROJETO.supabase.co/auth/v1/callback`) e cole as chaves em **Authentication → Sign In / Providers** no Supabase. Use `X_PROVIDER: "x"` para OAuth 2.0 ou `"twitter"` para OAuth 1.0a. A API do X pode cobrar por uso.
- **`"anonimo"`**: sem login. Ative **Allow anonymous sign-ins** no Supabase. A conta fica presa ao navegador e qualquer um pode digitar o @ de outra pessoa.

### 3. Publicar o site

**Netlify Drop:** entre em app.netlify.com/drop e arraste a pasta do projeto (com o seu `config.js`). Alternativas: Cloudflare Pages (upload da pasta) ou GitHub Pages.

## Moderação

- Denúncias chegam na tabela **reports** (Supabase → Table Editor).
- Para banir alguém: **Authentication → Users** → apague o usuário. Perfil, curtidas, matches e mensagens vão junto. As fotos ficam no Storage, na pasta com o id da pessoa, e precisam ser apagadas à parte.
- O chat aceita só texto (até 1000 caracteres).

## Limites do plano grátis do Supabase

- 500 MB de banco e 1 GB de fotos guardadas (cada foto é comprimida para cerca de 150 KB).
- **5 GB por mês de tráfego, contando o cache.** É o limite que acaba primeiro: cada cartão que aparece baixa as fotos do perfil. Com algumas centenas de pessoas usando ao mesmo tempo, ele estourou em um dia e meio, e o Supabase bloqueou login e banco até o mês virar. Para crescer, sirva as fotos de um lugar sem cobrança de tráfego (Cloudflare R2, por exemplo) ou use o plano Pro.
- 200 conexões simultâneas no chat em tempo real.
- O projeto pausa após 7 dias sem nenhum acesso. É só reativar no painel.

## Segurança e privacidade

- Cada pessoa só lê e edita o próprio perfil. Os perfis dos outros chegam só pelas funções `deck()` e `my_matches()`, com os campos do cartão e o aniversário trocado por 1º de janeiro.
- Conversas só são visíveis para as duas pessoas do match. Ninguém vê quem curtiu quem.
- **LGPD:** filiação partidária e opinião política são dados pessoais sensíveis. O cadastro pede consentimento explícito e a pessoa pode excluir a conta a qualquer momento. Não exporte nem compartilhe esses dados.
- **Só maiores de 18:** a data de nascimento é exigida e validada também no banco.
- **Número de filiação:** é digitado pela própria pessoa e não é conferido com o TSE nem com o partido.
- **Nome e marca do partido:** o site se apresenta como projeto independente de apoiadores. Não use o logo oficial sem autorização.

Achou uma falha de segurança? Abra uma issue sem detalhes técnicos públicos e peça um contato.

## Licença

[MIT](LICENSE)

# Missionários

Site de encontros feito por apoiadores do Partido Missão. Projeto independente, sem vínculo oficial com o partido.

- Perfil com 1 a 3 fotos, idade, bio, @ do X, filiação e porta-voz favorito
- Deslizar para curtir ou passar, filtros de idade e sexo
- Match e chat só de texto, em tempo real
- Funciona no computador e no celular

## Como é feito

Um site estático, sem etapa de build:

```
index.html            o site inteiro (HTML, CSS e JavaScript)
privacidade.html      política de privacidade (LGPD)
config.example.js     modelo de configuração: copie para config.js
supabase/schema.sql   banco de dados, regras de segurança (RLS) e funções
LEIA-ME.md            passo a passo para colocar no ar
```

- **Banco, login, fotos e chat:** [Supabase](https://supabase.com) (Postgres com Row Level Security)
- **Hospedagem:** qualquer hospedagem de arquivos estáticos (Netlify, Cloudflare Pages, GitHub Pages)

## Testar agora

Copie `config.example.js` para `config.js` e abra o `index.html` no navegador. Com o `SUPABASE_URL` vazio, o site abre em **modo demonstração**, com perfis fictícios e tudo salvo só no seu navegador.

Para colocar no ar com banco de verdade, siga o [LEIA-ME.md](LEIA-ME.md).

## Segurança e privacidade

- Cada pessoa só lê e edita o próprio perfil. Os perfis dos outros chegam só pelas funções `deck()` e `my_matches()`, com os campos do cartão.
- Conversas só são visíveis para as duas pessoas do match. Ninguém vê quem curtiu quem.
- Filiação partidária é dado sensível pela LGPD: o cadastro pede consentimento e a pessoa pode excluir a conta a qualquer momento.

Achou uma falha de segurança? Abra uma issue sem detalhes técnicos públicos e peça um contato.

## Licença

[MIT](LICENSE)

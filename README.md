# Bibul

Landing page de [bibul.fr](https://bibul.fr) — « La gourde qui rappelle à votre
enfant de boire ». Page statique autonome, déployée sur Cloudflare Pages.

```
.
├── index.html   ← le site (un seul fichier, tout est embarqué)
├── deploy.sh    ← déploiement guidé vers Cloudflare Pages
└── README.md
```

Le déploiement ne publie que `index.html` : le script le copie dans un dossier
temporaire avant l'envoi, pour que `deploy.sh`, ce README et `.claude/` ne se
retrouvent jamais accessibles sur le web.

## Déploiement

À lancer **depuis ton ordinateur**, pas depuis une session Claude Code distante :
la connexion Cloudflare ouvre ton navigateur, ce qui suppose un poste local.

```bash
./deploy.sh
```

Le script explique chaque étape avant de l'exécuter et demande confirmation
avant la connexion, la création du projet et le déploiement. Il ne touche
jamais à ton DNS : cette étape reste manuelle (voir plus bas).

Ce qu'il fait :

1. vérifie que `index.html` et Node.js sont présents ;
2. utilise Wrangler (via `npx wrangler@4`, sans rien installer globalement) ;
3. te connecte à Cloudflare (`wrangler login`) si ce n'est pas déjà fait ;
4. crée le projet Pages `bibul` s'il n'existe pas ;
5. déploie la page ;
6. vérifie que `https://bibul.pages.dev` répond `200`.

## Domaine personnalisé `bibul.fr`

**Wrangler ne peut pas faire cette étape.** Le CLI n'expose aucune commande
pour attacher un domaine à un projet Pages — `wrangler pages` se limite à
`dev`, `functions`, `project`, `deployment`, `deploy`, `secret` et `download`.

Comme `bibul.fr` est déjà géré sur ton compte Cloudflare, le tableau de bord
crée les enregistrements DNS automatiquement :

1. [dash.cloudflare.com](https://dash.cloudflare.com) → **Workers & Pages** → **bibul**
2. Onglet **Custom domains** → **Set up a custom domain**
3. Saisir `bibul.fr` (répéter pour `www.bibul.fr` si souhaité)
4. Cloudflare affiche le CNAME qu'il va créer → **Activate domain**

Vérification, quelques minutes plus tard :

```bash
dig +short bibul.fr
curl -I https://bibul.fr
```

Le certificat TLS est émis automatiquement par Cloudflare ; comptez jusqu'à
une quinzaine de minutes avant que `https://` soit pleinement opérationnel.

## Mettre à jour le site

Modifie `index.html`, puis relance :

```bash
./deploy.sh
```

Chaque déploiement crée une nouvelle version ; les précédentes restent
consultables et réactivables depuis l'onglet **Deployments** du tableau de bord.

## Dépendances externes

La page embarque tout son CSS et ses 9 images (en base64), et ne charge aucun
JavaScript externe. Elle appelle en revanche **deux polices Google Fonts** :

```html
<link href="https://fonts.googleapis.com/css2?family=Comfortaa:...&family=Nunito:..." rel="stylesheet">
```

Ça fonctionne sans réglage particulier sur Pages. Pour une page réellement
sans appel tiers (confidentialité, RGPD, performance en première visite), il
faudrait héberger les fichiers de police et les intégrer en `@font-face`.

## Historique

Ce dépôt hébergeait auparavant la page de présentation de David Bertrand.
Elle a été remplacée par Bibul, mais reste consultable dans l'historique git :

```bash
git show 2320eb2:index.html > david-bertrand.html
```

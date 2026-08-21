# Bibul — déploiement sur Cloudflare Pages

Landing page autonome pour `bibul.fr`, prête à déployer sur Cloudflare Pages.

```
bibul/
├── public/
│   └── index.html   ← le site (c'est ce dossier qui est publié)
├── deploy.sh        ← script de déploiement guidé
└── README.md        ← ce fichier
```

Seul le contenu de `public/` est mis en ligne. `deploy.sh` et ce README restent
en dehors du dossier publié, ils ne seront donc jamais accessibles sur le web.

## Déploiement

À lancer **depuis ton ordinateur**, pas depuis une session Claude Code distante :
la connexion Cloudflare ouvre ton navigateur, ce qui suppose un poste local.

```bash
git clone <ce-dépôt>
cd david-bertrand
./bibul/deploy.sh
```

Le script explique chaque étape avant de l'exécuter et demande confirmation
avant la connexion, la création du projet et le déploiement. Il ne touche
jamais à ton DNS : cette étape reste manuelle (voir plus bas).

Ce qu'il fait :

1. vérifie que `public/index.html` et Node.js sont présents ;
2. utilise Wrangler (via `npx wrangler@4`, sans rien installer globalement) ;
3. te connecte à Cloudflare (`wrangler login`) si ce n'est pas déjà fait ;
4. crée le projet Pages `bibul` s'il n'existe pas ;
5. déploie `public/` tel quel ;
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

Remplace `public/index.html`, puis relance :

```bash
./bibul/deploy.sh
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

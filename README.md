# Bibul

Landing page de [bibul.fr](https://bibul.fr) — « La gourde qui rappelle à votre
enfant de boire ». Page statique autonome, déployée sur Cloudflare Pages.

```
.
├── public/
│   └── index.html   ← le site (un seul fichier, tout est embarqué)
├── deploy.sh        ← déploiement en ligne de commande (optionnel)
└── README.md
```

Seul `public/` est publié. `deploy.sh` et ce README restent à la racine et ne
sont donc jamais accessibles sur le web.

## Déploiement — méthode recommandée (fonctionne depuis un téléphone)

Cloudflare Pages se branche directement sur ce dépôt GitHub et redéploie tout
seul à chaque `push` sur `main`. Aucun terminal, aucun outil à installer :
tout se fait depuis un navigateur, y compris mobile.

1. [dash.cloudflare.com](https://dash.cloudflare.com) → **Workers & Pages** → **Create** → **Pages**
2. **Connect to Git** → autoriser GitHub → choisir ce dépôt
3. Renseigner la configuration de build :

   | Champ                       | Valeur   |
   | --------------------------- | -------- |
   | Project name                | `bibul`  |
   | Production branch           | `main`   |
   | Framework preset            | `None`   |
   | Build command               | *(vide)* |
   | **Build output directory**  | `public` |

4. **Save and Deploy**

Le site est en ligne sur `https://bibul.pages.dev` au bout d'une minute environ.
Le champ **Build output directory** est le seul réglage qui compte : c'est lui
qui garantit que seul `public/` est publié.

## Domaine personnalisé `bibul.fr`

Comme `bibul.fr` est déjà géré sur ton compte Cloudflare, les enregistrements
DNS sont créés automatiquement — là aussi, faisable depuis un téléphone :

1. [dash.cloudflare.com](https://dash.cloudflare.com) → **Workers & Pages** → **bibul**
2. Onglet **Custom domains** → **Set up a custom domain**
3. Saisir `bibul.fr` (répéter pour `www.bibul.fr` si souhaité)
4. Cloudflare affiche le CNAME qu'il va créer → **Activate domain**

Le certificat TLS est émis automatiquement ; comptez jusqu'à une quinzaine de
minutes avant que `https://bibul.fr` soit pleinement opérationnel.

## Mettre à jour le site

Modifie `public/index.html` et pousse sur `main` : Cloudflare redéploie seul.
Chaque déploiement crée une nouvelle version ; les précédentes restent
consultables et réactivables depuis l'onglet **Deployments**.

## Déploiement — méthode ligne de commande (optionnelle)

`deploy.sh` fait la même chose depuis un ordinateur, sans passer par
l'intégration Git. Il n'est **pas** utilisable depuis un téléphone :
`wrangler login` ouvre une page sur `localhost` et suppose donc un poste local.

```bash
./deploy.sh
```

Le script explique chaque étape avant de l'exécuter et demande confirmation
avant la connexion, la création du projet et le déploiement. Il ne touche
jamais au DNS. Il utilise Wrangler via `npx wrangler@4`, sans rien installer
globalement.

À noter : Wrangler n'expose **aucune** commande pour attacher un domaine
personnalisé à un projet Pages — `wrangler pages` se limite à `dev`,
`functions`, `project`, `deployment`, `deploy`, `secret` et `download`. Cette
étape passe forcément par le tableau de bord, quelle que soit la méthode.

## Dépendances externes

La page embarque tout son CSS et ses 9 images (en base64), et ne charge aucun
JavaScript externe. Elle appelle en revanche **deux polices Google Fonts** :

```html
<link href="https://fonts.googleapis.com/css2?family=Comfortaa:...&family=Nunito:..." rel="stylesheet">
```

Ça fonctionne sans réglage particulier sur Pages. Pour une page réellement
sans appel tiers (confidentialité, RGPD, performance en première visite), il
faudrait héberger les fichiers de police et les intégrer en `@font-face`.

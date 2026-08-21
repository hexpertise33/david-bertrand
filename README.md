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

`bibul.fr` est enregistré chez **OVH**, et sa zone DNS est encore servie par
OVH :

```
bibul.fr  NS   dns106.ovh.net, ns106.ovh.net
bibul.fr  A    51.91.236.255            (parking OVH)
bibul.fr  MX   mx1/mx2/mx3.mail.ovh.net (email OVH actif)
```

Pour qu'un projet Pages réponde sur l'apex `bibul.fr`, Cloudflare doit gérer
la zone : un CNAME est interdit à l'apex d'un domaine (RFC 1034), et seul
Cloudflare sait contourner ça par *CNAME flattening*. Il faut donc déléguer
les serveurs de noms d'OVH vers Cloudflare.

### ⚠️ À vérifier avant de basculer : l'email

Déléguer les serveurs de noms déplace **toute** la zone, email compris. Les
trois enregistrements MX ci-dessus doivent impérativement être présents dans
la zone Cloudflare avant la bascule, sinon la messagerie de `bibul.fr` cesse
de fonctionner. Cloudflare les importe normalement lors du scan initial —
c'est à contrôler explicitement, pas à supposer.

### 1. Ajouter le domaine à Cloudflare

1. [dash.cloudflare.com](https://dash.cloudflare.com) → **Add a site** → `bibul.fr`
2. Choisir le plan **Free**
3. Cloudflare scanne la zone OVH et liste les enregistrements trouvés →
   **vérifier la présence des 3 MX `mail.ovh.net`**, les ajouter à la main sinon
4. **Continue** → Cloudflare affiche deux serveurs de noms, de la forme
   `xxx.ns.cloudflare.com` et `yyy.ns.cloudflare.com`

### 2. Déléguer depuis OVH

1. [ovh.com/manager](https://www.ovh.com/manager) → **Web Cloud** → **Noms de domaine** → `bibul.fr`
2. Onglet **Serveurs DNS** → **Modifier les serveurs DNS**
3. Remplacer `dns106.ovh.net` et `ns106.ovh.net` par les deux de Cloudflare
4. Valider

La propagation prend de quelques heures à 24 h pour un `.fr`. Cloudflare
envoie un email dès que la zone est active.

### 3. Attacher le domaine au projet Pages

Une fois la zone active chez Cloudflare :

1. **Workers & Pages** → **bibul** → onglet **Custom domains**
2. **Set up a custom domain** → `bibul.fr` (répéter pour `www.bibul.fr`)
3. Cloudflare crée l'enregistrement lui-même → **Activate domain**

Le certificat TLS est émis automatiquement ; comptez jusqu'à une quinzaine de
minutes avant que `https://bibul.fr` réponde.

### Variante sans toucher aux serveurs de noms

Si tu préfères laisser le DNS chez OVH, seul le sous-domaine `www` peut
pointer vers Pages :

- chez OVH, un CNAME `www` → `bibul.pages.dev`
- puis une redirection OVH de `bibul.fr` vers `https://www.bibul.fr`

L'email n'est pas touché, mais l'apex ne sert alors qu'une redirection.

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

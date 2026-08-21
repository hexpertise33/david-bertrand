#!/usr/bin/env bash
#
# Déploiement de la landing page Bibul sur Cloudflare Pages.
#
# À lancer depuis TON ordinateur (pas depuis une session Claude Code distante) :
# l'étape de connexion ouvre ton navigateur, et le réseau doit pouvoir joindre
# api.cloudflare.com.
#
#   ./deploy.sh
#
set -euo pipefail

PROJECT="bibul"
DOMAIN="bibul.fr"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info()  { printf '\n\033[1;34m▸ %s\033[0m\n' "$1"; }
ok()    { printf '\033[1;32m✓ %s\033[0m\n' "$1"; }
warn()  { printf '\033[1;33m! %s\033[0m\n' "$1"; }
die()   { printf '\n\033[1;31m✗ %s\033[0m\n' "$1" >&2; exit 1; }

confirm() {
  local reply
  read -r -p "$1 [o/N] " reply
  [[ "$reply" =~ ^[oOyY]$ ]] || die "Annulé."
}

# ---------------------------------------------------------------- 0. contrôles
info "Étape 0 — Vérification du contenu à déployer."
[[ -f "$DIR/index.html" ]] || die "Introuvable : $DIR/index.html"
ok "index.html trouvé ($(du -h "$DIR/index.html" | cut -f1))."

command -v node >/dev/null 2>&1 || die "Node.js n'est pas installé. Voir https://nodejs.org"
ok "Node $(node -v)."

# ------------------------------------------------------------------ 1. wrangler
info "Étape 1 — Mise à disposition de Wrangler, le CLI de Cloudflare."
if command -v wrangler >/dev/null 2>&1; then
  WRANGLER=(wrangler)
  ok "Wrangler déjà installé ($(wrangler --version 2>/dev/null | tail -1))."
else
  WRANGLER=(npx --yes wrangler@4)
  warn "Wrangler n'est pas installé globalement : utilisation de 'npx wrangler@4'"
  warn "(rien n'est installé durablement sur ta machine, c'est volontaire)."
fi

# -------------------------------------------------------------------- 2. login
info "Étape 2 — Connexion à ton compte Cloudflare (ouvre ton navigateur)."
if "${WRANGLER[@]}" whoami >/dev/null 2>&1; then
  ok "Déjà connecté :"
  "${WRANGLER[@]}" whoami 2>/dev/null | grep -i -E 'account|email' || true
else
  echo "Une fenêtre de navigateur va s'ouvrir pour t'authentifier chez Cloudflare."
  confirm "Lancer la connexion maintenant ?"
  "${WRANGLER[@]}" login
  ok "Connecté."
fi

# ------------------------------------------------------------------- 3. projet
info "Étape 3 — Création du projet Cloudflare Pages « $PROJECT » (s'il n'existe pas)."
if "${WRANGLER[@]}" pages project list 2>/dev/null | grep -q -E "(^|[[:space:]])${PROJECT}([[:space:]]|$)"; then
  ok "Le projet « $PROJECT » existe déjà — on le réutilise."
else
  confirm "Créer le projet Pages « $PROJECT » ?"
  "${WRANGLER[@]}" pages project create "$PROJECT" --production-branch main
  ok "Projet créé."
fi

# -------------------------------------------------------------- 4. déploiement
# index.html vit à la racine du dépôt, à côté de deploy.sh, README.md et .claude/.
# On ne publie donc pas la racine telle quelle : on passe par un dossier
# temporaire qui ne contient que la page, pour garantir que rien d'autre ne se
# retrouve en ligne.
info "Étape 4 — Envoi de index.html vers Cloudflare Pages (le HTML n'est pas modifié)."
confirm "Déployer maintenant ?"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp "$DIR/index.html" "$STAGE/index.html"

"${WRANGLER[@]}" pages deploy "$STAGE" \
  --project-name "$PROJECT" \
  --branch main \
  --commit-dirty=true

# ------------------------------------------------------------------ 5. contrôle
info "Étape 5 — Vérification de l'URL *.pages.dev."
PAGES_URL="https://${PROJECT}.pages.dev"
sleep 5
CODE="$(curl -s -o /dev/null -w '%{http_code}' "$PAGES_URL" || echo 000)"
if [[ "$CODE" == "200" ]]; then
  ok "$PAGES_URL répond HTTP 200."
else
  warn "$PAGES_URL a répondu HTTP $CODE — la première propagation peut prendre ~1 min."
  warn "Réessaie : curl -I $PAGES_URL"
fi

# -------------------------------------------------------------- 6. domaine perso
info "Étape 6 — Domaine personnalisé $DOMAIN."
cat <<EOF

  Wrangler ne sait PAS attacher un domaine personnalisé à un projet Pages
  (aucune sous-commande ne le permet). Cela se fait au tableau de bord, et
  comme $DOMAIN est déjà géré sur ton compte Cloudflare, les enregistrements
  DNS seront créés automatiquement — tu gardes la main sur cette étape :

    1. https://dash.cloudflare.com → Workers & Pages → $PROJECT
    2. Onglet « Custom domains » → « Set up a custom domain »
    3. Saisir : $DOMAIN  (puis recommencer pour www.$DOMAIN si tu le veux)
    4. Cloudflare affiche le CNAME qu'il va créer → « Activate domain »

  Puis vérifie la propagation (quelques minutes) :

    dig +short $DOMAIN
    curl -I https://$DOMAIN

EOF

ok "Déploiement terminé."
echo
echo "  URL Pages   : $PAGES_URL"
echo "  URL finale  : https://$DOMAIN  (après l'étape 6)"
echo

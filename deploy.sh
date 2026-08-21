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
PUBLIC="$DIR/public"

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
[[ -f "$PUBLIC/index.html" ]] || die "Introuvable : $PUBLIC/index.html"
ok "public/index.html trouvé ($(du -h "$PUBLIC/index.html" | cut -f1))."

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
# Attention : `wrangler whoami` sort en code 0 même sans authentification, en
# affichant « You are not authenticated ». Le code de retour ne dit donc rien —
# il faut lire la sortie, et n'admettre la session que sur un signe positif.
WHOAMI="$("${WRANGLER[@]}" whoami 2>&1 || true)"
if grep -qi 'account id' <<<"$WHOAMI" && ! grep -qi 'not authenticated' <<<"$WHOAMI"; then
  ok "Déjà connecté :"
  grep -i -E 'account name|account id|email' <<<"$WHOAMI" | head -3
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
  # Si la liste précédente a échoué silencieusement, le projet peut exister
  # malgré tout : on ne traite comme fatal que les autres erreurs.
  if CREATE_OUT="$("${WRANGLER[@]}" pages project create "$PROJECT" --production-branch main 2>&1)"; then
    ok "Projet créé."
  elif grep -qi 'already exists' <<<"$CREATE_OUT"; then
    ok "Le projet « $PROJECT » existe déjà — on le réutilise."
  else
    printf '%s\n' "$CREATE_OUT" >&2
    die "Création du projet impossible (voir l'erreur ci-dessus)."
  fi
fi

# -------------------------------------------------------------- 4. déploiement
# Seul public/ part en ligne : deploy.sh, README.md et .claude/ restent à la
# racine et ne sont donc jamais accessibles sur le web.
info "Étape 4 — Envoi de public/ vers Cloudflare Pages (le HTML n'est pas modifié)."
confirm "Déployer maintenant ?"

"${WRANGLER[@]}" pages deploy "$PUBLIC" \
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
  (aucune sous-commande ne le permet), et $DOMAIN est encore délégué à OVH.
  Il faut donc d'abord confier la zone à Cloudflare — la marche à suivre
  complète, avec la précaution à prendre sur les MX (email OVH), est dans
  le README, section « Domaine personnalisé ».

  En résumé :

    1. dash.cloudflare.com → Add a site → $DOMAIN  (vérifier les MX importés)
    2. OVH → Noms de domaine → $DOMAIN → Serveurs DNS → ceux de Cloudflare
    3. Une fois la zone active : Workers & Pages → $PROJECT
       → Custom domains → Set up a custom domain → $DOMAIN

  Puis vérifie la propagation :

    dig +short NS $DOMAIN
    dig +short MX $DOMAIN
    curl -I https://$DOMAIN

EOF

ok "Déploiement terminé."
echo
echo "  URL Pages   : $PAGES_URL"
echo "  URL finale  : https://$DOMAIN  (après l'étape 6)"
echo

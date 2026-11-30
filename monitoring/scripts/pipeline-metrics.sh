#!/usr/bin/env bash
set -euo pipefail

# Détection automatique du dépôt OWNER/REPO depuis git ou via argument
REPO_FULL="${1:-$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || echo "marsologie12/epf-projet-cicd")}"
CI_WORKFLOW="${2:-ci.yml}"
RELEASE_WORKFLOW="${3:-release.yml}"
PUSHGATEWAY_URL="${PUSHGATEWAY_URL:-http://localhost:9091}"

echo "Analyse du dépôt : $REPO_FULL"

# 1. Récupération des 50 derniers runs terminés du workflow CI
CI_DATA=$(gh api "repos/$REPO_FULL/actions/workflows/$CI_WORKFLOW/runs?per_page=50&status=completed" \
  --jq '.workflow_runs[] | [.conclusion, .created_at, .updated_at] | @tsv')

if [ -z "$CI_DATA" ]; then
  echo "Aucun run trouvé pour $CI_WORKFLOW."
  exit 1
fi

# 2. Calcul des durées (en secondes) et du taux d'échec
DURATIONS_FILE=$(mktemp)
trap 'rm -f "$DURATIONS_FILE"' EXIT

TOTAL_RUNS=0
FAILED_RUNS=0
MIN_CREATED_AT=""

while IFS=$'\t' read -r conclusion created_at updated_at; do
  TOTAL_RUNS=$((TOTAL_RUNS + 1))
  
  if [ "$conclusion" = "failure" ]; then
    FAILED_RUNS=$((FAILED_RUNS + 1))
  fi

  # Conversion ISO-8601 -> timestamp Unix (compatible Linux GNU date)
  start_ts=$(date -d "$created_at" +%s)
  end_ts=$(date -d "$updated_at" +%s)
  duration=$((end_ts - start_ts))
  [ "$duration" -lt 0 ] && duration=0
  echo "$duration" >> "$DURATIONS_FILE"

  # On garde la date du plus ancien run de la fenêtre pour borner les releases
  MIN_CREATED_AT="$created_at"
done <<< "$CI_DATA"

# Tri des durées pour calculer la médiane (p50) et le p95
sort -n "$DURATIONS_FILE" -o "$DURATIONS_FILE"
COUNT=$(wc -l < "$DURATIONS_FILE")

P50_IDX=$(( (COUNT + 1) / 2 ))
P95_IDX=$(( (95 * COUNT + 99) / 100 ))
[ "$P95_IDX" -gt "$COUNT" ] && P95_IDX="$COUNT"

MEDIAN_SEC=$(sed -n "${P50_IDX}p" "$DURATIONS_FILE")
P95_SEC=$(sed -n "${P95_IDX}p" "$DURATIONS_FILE")
FAILURE_RATE=$(awk "BEGIN { printf \"%.2f\", ($FAILED_RUNS / $TOTAL_RUNS) * 100 }")

# 3. Nombre de versions publiées sur la même période (runs réussis du workflow Release)
RELEASES_COUNT=$(gh api "repos/$REPO_FULL/actions/workflows/$RELEASE_WORKFLOW/runs?per_page=100&status=completed" \
  --jq "[.workflow_runs[] | select(.conclusion == \"success\" and .created_at >= \"$MIN_CREATED_AT\")] | length" 2>/dev/null || echo "0")

# Affichage des résultats
echo "--------------------------------------------------"
echo "Métriques CI/CD ($TOTAL_RUNS derniers runs CI) :"
echo "  • Durée médiane (p50) : ${MEDIAN_SEC}s"
echo "  • Durée p95           : ${P95_SEC}s"
echo "  • Taux d'échec        : ${FAILURE_RATE}% ($FAILED_RUNS/$TOTAL_RUNS)"
echo "  • Versions publiées   : $RELEASES_COUNT (depuis $MIN_CREATED_AT)"
echo "--------------------------------------------------"

# 4. Bonus : Envoi vers Prometheus Pushgateway (si accessible)
if curl -s -o /dev/null "$PUSHGATEWAY_URL/-/ready"; then
  cat <<EOF | curl -s --data-binary @- "$PUSHGATEWAY_URL/metrics/job/github_pipeline/repo/${REPO_FULL//\//_}"
# HELP github_ci_duration_median_seconds Durée médiane des runs CI (secondes)
# TYPE github_ci_duration_median_seconds gauge
github_ci_duration_median_seconds $MEDIAN_SEC
# HELP github_ci_duration_p95_seconds Durée p95 des runs CI (secondes)
# TYPE github_ci_duration_p95_seconds gauge
github_ci_duration_p95_seconds $P95_SEC
# HELP github_ci_failure_rate_percent Taux d'échec des runs CI (%)
# TYPE github_ci_failure_rate_percent gauge
github_ci_failure_rate_percent $FAILURE_RATE
# HELP github_releases_published_total Nombre de releases publiées sur la période
# TYPE github_releases_published_total gauge
github_releases_published_total $RELEASES_COUNT
EOF
  echo "Métriques envoyées à la Pushgateway ($PUSHGATEWAY_URL)."
fi

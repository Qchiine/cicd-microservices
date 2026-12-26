#!/bin/sh
# Score de qualite pondere calcule a partir des metriques SonarQube.
# Usage : quality-gate.sh <cle:nom> ... (avec SONAR_TOKEN exporte)
set -u

SONAR_HOST="${SONAR_HOST:-http://host.docker.internal:9999}"
SEUIL_ROUGE="${SEUIL_ROUGE:-60}"
SEUIL_ORANGE="${SEUIL_ORANGE:-80}"

if [ "$#" -eq 0 ]; then
    echo "Aucun projet a evaluer" >&2
    exit 2
fi

valeur() {
    metric=$2
    printf '%s' "$1" | tr '{' '\n' | grep "\"metric\":\"$metric\"" | sed -n "s/.*\"value\":\"\([^\"]*\)\".*/\1/p"
}

note_finale=100

for couple in "$@"; do
    cle=$(printf '%s' "$couple" | cut -d: -f1)
    nom=$(printf '%s' "$couple" | cut -d: -f2)

    echo "Diagnostic : SONAR_TOKEN=${#SONAR_TOKEN} caracteres, cible $SONAR_HOST, projet $cle" >&2
    reponse=$(curl -s -u "${SONAR_TOKEN:-}:" \
        "$SONAR_HOST/api/measures/component?component=$cle&metricKeys=bugs,vulnerabilities,code_smells,coverage,duplicated_lines_density")
    if [ -z "$reponse" ]; then
        echo "Mesures indisponibles pour $nom" >&2
        exit 1
    fi

    bugs=$(valeur "$reponse" bugs); bugs=${bugs:-0}
    vulnerabilites=$(valeur "$reponse" vulnerabilities); vulnerabilites=${vulnerabilites:-0}
    code_smells=$(valeur "$reponse" code_smells); code_smells=${code_smells:-0}
    couverture=$(valeur "$reponse" coverage); couverture=${couverture:-0}
    duplication=$(valeur "$reponse" duplicated_lines_density); duplication=${duplication:-0}

    note=$(awk -v b="$bugs" -v v="$vulnerabilites" -v c="$code_smells" \
               -v cov="$couverture" -v dup="$duplication" 'BEGIN {
        p = b * 8 + v * 15 + c * 0.4 + (100 - cov) * 0.35 + dup * 1.2;
        if (p > 100) p = 100;
        printf "%.1f", 100 - p
    }')

    echo "$nom : bugs=$bugs vulnerabilites=$vulnerabilites code_smells=$code_smells couverture=$couverture% duplication=$duplication% -> note=$note/100"

    note_finale=$(awk -v a="$note_finale" -v b="$note" 'BEGIN { printf "%.1f", (a < b) ? a : b }')
done

echo "Score global (plus faible des services) : $note_finale/100"

if awk -v n="$note_finale" -v s="$SEUIL_ROUGE" 'BEGIN { exit !(n < s) }'; then
    echo "ECHEC : score inferieur au seuil rouge ($SEUIL_ROUGE)"
    exit 1
fi

if awk -v n="$note_finale" -v s="$SEUIL_ORANGE" 'BEGIN { exit !(n < s) }'; then
    echo "AVERTISSEMENT : score inferieur au seuil orange ($SEUIL_ORANGE)"
    exit 0
fi

echo "SUCCES : score au-dessus du seuil orange"

#!/bin/sh
# Verification post-deploiement des services exposes par docker compose.
set -eu

attente="${ATTENTE:-180}"
debut=$(date +%s)

verifie() {
    nom="$1"
    url="$2"
    while [ $(( $(date +%s) - debut )) -lt "$attente" ]; do
        if curl -s -f -o /dev/null "$url"; then
            echo "$nom : $url repond"
            return 0
        fi
        sleep 5
    done
    echo "$nom : $url injoignable apres ${attente}s" >&2
    return 1
}

verifie "eureka" "http://localhost:8761/"
verifie "car-service" "http://localhost:8082/srv-rest/cars"
verifie "client-service" "http://localhost:8081/srv-rest/clients"
verifie "gateway" "http://localhost:8888/"

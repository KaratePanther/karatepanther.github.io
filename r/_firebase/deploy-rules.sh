#!/bin/zsh
# Deploy firestore.rules to Firebase project antonko-plates with your gcloud login (no firebase CLI).
# Usage: ./deploy-rules.sh <ANTON_UID>     (uid from Firebase console > Authentication > Users)
set -e
P=antonko-plates; DIR=${0:A:h}; WHO=${1:?usage: deploy-rules.sh <uid>}
T=$(gcloud auth print-access-token)
H=(-H "Authorization: Bearer $T" -H "x-goog-user-project: $P" -H "Content-Type: application/json")
SRC=$(sed "s/ANTON_UID/${WHO}/" "$DIR/firestore.rules" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))')
RS=$(curl -sS -X POST "${H[@]}" "https://firebaserules.googleapis.com/v1/projects/${P}/rulesets" \
  -d "{\"source\":{\"files\":[{\"name\":\"firestore.rules\",\"content\":${SRC}}]}}" \
  | python3 -c 'import json,sys;j=json.load(sys.stdin);print(j["name"]) if "name" in j else sys.exit(json.dumps(j))')
echo "ruleset: $RS"
REL="projects/${P}/releases/cloud.firestore"
if curl -sS -X PATCH "${H[@]}" "https://firebaserules.googleapis.com/v1/${REL}" \
     -d "{\"release\":{\"name\":\"${REL}\",\"rulesetName\":\"${RS}\"}}" | grep -q rulesetName; then
  echo "released (updated)"
else
  curl -sS -X POST "${H[@]}" "https://firebaserules.googleapis.com/v1/projects/${P}/releases" \
    -d "{\"name\":\"${REL}\",\"rulesetName\":\"${RS}\"}" | grep -q rulesetName && echo "released (new)"
fi

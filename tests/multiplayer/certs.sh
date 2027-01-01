#!/usr/bin/env bash
# Throwaway certificates like the ones the installer makes: good (ca.crt is the copy the players have), wrong (an impostor with the same name), old (expired). Usage: certs.sh FOLDER
set -e; cd "$1"; umask 077
make() { # name, first day, last day
  openssl req -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -subj /CN=greencollar-server -keyout "$1.key" -out "$1.csr" 2>/dev/null
  printf 'subjectAltName=DNS:greencollar-server\n' >"$1.ext"; : >"$1.idx"; echo 01 >"$1.srl"
  printf '[ca]\ndefault_ca=d\n[d]\ndatabase=%s.idx\nserial=%s.srl\nnew_certs_dir=.\ndefault_md=sha256\npolicy=p\n[p]\ncommonName=supplied\n' "$1" "$1" >"$1.cnf"
  openssl ca -batch -selfsign -config "$1.cnf" -keyfile "$1.key" -in "$1.csr" -out "$1.crt" -extfile "$1.ext" -startdate "$2" -enddate "$3" -notext 2>/dev/null
}
for n in good wrong; do make $n 20250101000000Z 20541231000000Z; done
make old 20240101000000Z 20240201000000Z
cp good.crt ca.crt
echo "localhost:${2:-7777}#$(openssl x509 -in good.crt -outform DER | openssl base64 -A)" >card

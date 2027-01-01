#!/usr/bin/env bash
# A throwaway certificate authority and the certificates of the tests, for "localhost" only. Usage: certs.sh FOLDER
set -e; cd "$1"; umask 077
q() { openssl "$@" 2>/dev/null; }
q req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Test authority" -keyout ca.key -out ca.crt
make() { # name, host, first day, last day
  q req -newkey rsa:2048 -nodes -subj "/CN=$2" -keyout "$1.key" -out "$1.csr"
  printf 'subjectAltName=DNS:%s\nbasicConstraints=CA:FALSE\n' "$2" >"$1.ext"; : >"$1.idx"; echo 01 >"$1.srl"
  printf '[ca]\ndefault_ca=d\n[d]\ndatabase=%s.idx\nserial=%s.srl\nnew_certs_dir=.\ndefault_md=sha256\npolicy=p\nunique_subject=no\n[p]\ncommonName=supplied\n' "$1" "$1" >"$1.cnf"
  q ca -batch -config "$1.cnf" -cert ca.crt -keyfile ca.key -in "$1.csr" -out "$1.crt" -extfile "$1.ext" -startdate "$3" -enddate "$4" -notext
}
now=$(date -u +%Y%m%d000000Z); soon=$(date -u -d '+30 days' +%Y%m%d000000Z)
make good localhost "$(date -u -d -2days +%Y%m%d000000Z)" "$soon"
make wrong elsewhere.test "$(date -u -d -2days +%Y%m%d000000Z)" "$soon"
make new localhost "$(date -u -d -1days +%Y%m%d000000Z)" "$(date -u -d "+60 days" +%Y%m%d000000Z)"
make old localhost 20240101000000Z 20240201000000Z

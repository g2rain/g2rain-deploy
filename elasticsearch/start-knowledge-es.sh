#!/bin/bash
set -eu

if [[ $EUID == 0 ]]; then
  if [[ ${1:-} == eswrapper ]]; then
    # Docker 首次创建绑定挂载目录时可能使用 root 属主。只调整目录本身，保留已有文件。
    for dir in /usr/share/elasticsearch/data /usr/share/elasticsearch/snapshots; do
      chown elasticsearch:0 "$dir"
      chmod u+rwx "$dir"
    done
  fi
  exec setpriv --reuid=elasticsearch --regid=0 --clear-groups /bin/bash "$0" "$@"
fi

if [[ ${1:-} != eswrapper ]]; then
  exec /usr/local/bin/docker-entrypoint.sh "$@"
fi

ready_file=/tmp/g2rain-knowledge-es-ready
rm -f "$ready_file"
export ELASTICSEARCH_URL=http://127.0.0.1:9200
export ELASTICSEARCH_PASSWORD="${ELASTIC_PASSWORD:?ELASTIC_PASSWORD is required}"

/usr/local/bin/docker-entrypoint.sh "$@" &
es_pid=$!
/bin/sh /bootstrap/init-knowledge-index.sh &
init_pid=$!

stop() {
  if [[ -n $init_pid ]]; then
    kill -TERM "$init_pid" 2>/dev/null || true
  fi
  kill -TERM "$es_pid" 2>/dev/null || true
  wait "$es_pid" || true
}
trap 'stop; exit 143' TERM
trap 'stop; exit 130' INT

while kill -0 "$es_pid" 2>/dev/null && kill -0 "$init_pid" 2>/dev/null; do
  sleep 1
done
if ! kill -0 "$es_pid" 2>/dev/null || ! wait "$init_pid"; then
  echo "Elasticsearch startup or knowledge bootstrap failed" >&2
  stop
  exit 1
fi
init_pid=
touch "$ready_file"
wait "$es_pid"

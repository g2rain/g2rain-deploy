#!/bin/sh
set -eu
stage=configuration
cleanup_needed=false
on_exit() {
  status=$?
  if [ "$status" -ne 0 ]; then
    echo "Elasticsearch Knowledge bootstrap failed: stage=$stage exit=$status" >&2
  fi
  if [ "$cleanup_needed" = true ]; then
    cleanup
  fi
}
trap on_exit 0

es_url="${ELASTICSEARCH_URL:-http://elasticsearch:9200}"
admin_user="${ELASTICSEARCH_BOOTSTRAP_USERNAME:-elastic}"
admin_password="${ELASTICSEARCH_PASSWORD:?ELASTICSEARCH_PASSWORD is required}"
knowledge_user="${ELASTICSEARCH_KNOWLEDGE_USERNAME:-knowledge_service}"
knowledge_password="${ELASTICSEARCH_KNOWLEDGE_PASSWORD:?ELASTICSEARCH_KNOWLEDGE_PASSWORD is required}"
index_version="${KNOWLEDGE_ES_INDEX_VERSION:-v1}"
read_alias="${KNOWLEDGE_ES_READ_ALIAS:-g2rain_knowledge_chunks_read}"
write_alias="${KNOWLEDGE_ES_WRITE_ALIAS:-g2rain_knowledge_chunks_write}"
analyzer="${KNOWLEDGE_ES_ANALYZER:-smartcn}"
physical_index="g2rain_knowledge_chunks_${index_version}"
require_smartcn="${KNOWLEDGE_ES_REQUIRE_SMARTCN:-true}"

command -v jq >/dev/null 2>&1 ||
  { echo "Knowledge ES bootstrap requires jq; rebuild the Elasticsearch image" >&2; exit 2; }

case "$index_version" in ''|*[!a-z0-9_-]*) echo "Invalid Elasticsearch index version" >&2; exit 2 ;; esac
case "$read_alias" in ''|*[!a-z0-9_-]*) echo "Invalid Elasticsearch read alias" >&2; exit 2 ;; esac
case "$write_alias" in ''|*[!a-z0-9_-]*) echo "Invalid Elasticsearch write alias" >&2; exit 2 ;; esac
case "$knowledge_user" in ''|*[!a-zA-Z0-9_-]*) echo "Invalid Elasticsearch knowledge username" >&2; exit 2 ;; esac
case "$analyzer" in ''|*[!a-zA-Z0-9_-]*) echo "Invalid Elasticsearch analyzer" >&2; exit 2 ;; esac
# 此值将嵌入 JSON；生产 Secret 请使用不含双引号、反斜杠或换行的常规密码字符集。
case "$knowledge_password" in *\\*|*\"*) echo "Elasticsearch knowledge password contains unsupported JSON characters" >&2; exit 2 ;; esac

request() {
  curl --silent --show-error --fail --max-time 30 --user "$admin_user:$admin_password" "$@"
}

stage=cluster_health
attempt=1
while ! request --max-time 8 "$es_url/_cluster/health?wait_for_status=yellow&timeout=5s" >/dev/null; do
  if [ "$attempt" -ge 30 ]; then
    echo "Elasticsearch did not become ready in time" >&2
    exit 1
  fi
  attempt=$((attempt + 1))
  sleep 2
done

stage=plugin_check
# SmartCN 为官方额外分析插件；默认分析器依赖它时必须先确认全节点已安装。
if [ "$analyzer" = "smartcn" ] || [ "$require_smartcn" = "true" ]; then
  plugins_json=$(request "$es_url/_nodes/plugins")
  echo "$plugins_json" | grep -q '"analysis-smartcn"' \
    || { echo "analysis-smartcn plugin missing; refuse index bootstrap (use g2rain/elasticsearch-smartcn image)" >&2; exit 1; }
fi

stage=index_and_aliases
status=$(curl --silent --show-error --output /dev/null --write-out '%{http_code}' \
  --user "$admin_user:$admin_password" "$es_url/$physical_index")
case "$status" in
  200) ;;
  404)
    sed "s/__ANALYZER__/$analyzer/g" /bootstrap/knowledge-index-v1.json \
      | request -H 'Content-Type: application/json' -X PUT "$es_url/$physical_index" --data-binary @- \
      || { echo "Create index $physical_index failed (often missing analyzer plugin)" >&2; exit 1; }
    ;;
  *) echo "Cannot inspect index $physical_index (HTTP $status)" >&2; exit 1 ;;
esac

# 仅在两个别名都不存在时首次绑定，防止初始化容器覆盖迁移工具已切换的别名。
read_status=$(curl --silent --output /dev/null --write-out '%{http_code}' --user "$admin_user:$admin_password" "$es_url/_alias/$read_alias")
write_status=$(curl --silent --output /dev/null --write-out '%{http_code}' --user "$admin_user:$admin_password" "$es_url/_alias/$write_alias")
if [ "$read_status" = 404 ] && [ "$write_status" = 404 ]; then
  request -H 'Content-Type: application/json' -X POST "$es_url/_aliases" --data "{\"actions\":[{\"add\":{\"index\":\"$physical_index\",\"alias\":\"$read_alias\"}},{\"add\":{\"index\":\"$physical_index\",\"alias\":\"$write_alias\",\"is_write_index\":true}}]}" >/dev/null
elif [ "$read_status" != 200 ] || [ "$write_status" != 200 ]; then
  echo "Read/write aliases must either both exist or both be absent" >&2
  exit 1
fi

# Resolve the live aliases, including aliases already moved during migration.
read_targets=$(request "$es_url/_alias/$read_alias")
write_targets=$(request "$es_url/_alias/$write_alias")
write_index=$(printf '%s' "$write_targets" | jq -er --arg alias "$write_alias" '
  to_entries as $entries
  | [$entries[] | select(.value.aliases[$alias].is_write_index == true)] as $writers
  | if ($writers | length) == 1 then $writers[0].key
    elif ($entries | length) == 1 and $entries[0].value.aliases[$alias].is_write_index != false
    then $entries[0].key
    else error("Knowledge write alias has no unique write index") end')
if ! printf '%s' "$read_targets" | jq -e --arg index "$write_index" 'has($index)' >/dev/null; then
  echo "Cannot verify that Knowledge read alias $read_alias includes write index $write_index" >&2
  exit 1
fi

stage=business_role
# Update-by-query performs internal writes using concrete index names.
# Its refresh=true also requires the index refresh action on those targets.
role=$(jq -nc --arg read "$read_alias" --arg write "$write_alias" \
  --argjson reads "$read_targets" --argjson writes "$write_targets" '
  {cluster: [], indices: [
    {names: ([$read] + ($reads | keys) | unique), privileges: ["read","view_index_metadata"]},
    {names: ([$write] + ($writes | keys) | unique), privileges: ["read","write","view_index_metadata","maintenance"]}
  ]}')
request -H 'Content-Type: application/json' -X PUT "$es_url/_security/role/knowledge_projection" --data "$role" >/dev/null
stage=business_user
user_status=$(curl --silent --output /dev/null --write-out '%{http_code}' --user "$admin_user:$admin_password" "$es_url/_security/user/$knowledge_user")
if [ "$user_status" = 404 ]; then
  request -H 'Content-Type: application/json' -X POST "$es_url/_security/user/$knowledge_user" --data "{\"password\":\"$knowledge_password\",\"roles\":[\"knowledge_projection\"],\"full_name\":\"G2Rain knowledge projection\"}" >/dev/null
elif [ "$user_status" != 200 ]; then
  echo "Cannot inspect Elasticsearch user $knowledge_user (HTTP $user_status)" >&2
  exit 1
fi

echo "Checking Knowledge projection as $knowledge_user through $write_alias ($write_index)"

business_request() {
  curl --silent --show-error --fail-with-body --max-time 30 --user "$knowledge_user:$knowledge_password" "$@"
}

probe_id="g2rain-readiness-$(cat /proc/sys/kernel/random/uuid)"
cleanup_needed=false
cleanup() {
  if [ "$cleanup_needed" = true ]; then
    business_request -X DELETE "$es_url/$write_alias/_doc/$probe_id?refresh=true" >/dev/null 2>&1 ||
      request -X DELETE "$es_url/$write_index/_doc/$probe_id?refresh=true" >/dev/null 2>&1 ||
      echo "Could not clean up private readiness probe $probe_id" >&2
  fi
}
stage=probe_bulk
cleanup_needed=true
bulk=$(printf '{"create":{"_id":"%s"}}\n{"organ_id":"%s","visibility":"PRIVATE","searchable":false,"projection_version":0}\n' "$probe_id" "$probe_id" |
  business_request -H 'Content-Type: application/x-ndjson' -X POST "$es_url/$write_alias/_bulk?refresh=wait_for" --data-binary @-)
printf '%s' "$bulk" | jq -e '.errors == false and (.items | length) == 1' >/dev/null ||
  { printf '%s\n' "$bulk" | jq -c '[.items[].create | {status, error}]' >&2; exit 1; }

update_query=$(jq -nc --arg id "$probe_id" --arg source "
  if (ctx._source.projection_version != null && ctx._source.projection_version > params.projectionVersion) {
    ctx.op = 'noop';
  } else {
    ctx._source.searchable = params.searchable;
    ctx._source.projection_version = params.projectionVersion;
    ctx._source.visibility = params.visibility;
  }
" '
  {query:{ids:{values:[$id]}},script:{lang:"painless",
    source:$source,params:{projectionVersion:1,searchable:true,visibility:"PRIVATE"}}}')
stage=probe_update
if ! updated=$(business_request -H 'Content-Type: application/json' -X POST "$es_url/$write_alias/_update_by_query?refresh=true" --data-binary "$update_query"); then
  printf '%s\n' "$updated" | jq -c '{status,error:{type:.error.type,reason:.error.reason,root_cause:.error.root_cause}}' >&2 || true
  exit 1
fi
printf '%s' "$updated" | jq -e '.updated == 1 and .timed_out == false and (.failures | length) == 0' >/dev/null ||
  { printf '%s\n' "$updated" | jq -c '{total,updated,noops,version_conflicts,timed_out,failures}' >&2; exit 1; }

verify_query=$(jq -nc --arg id "$probe_id" '
  {query:{bool:{filter:[{ids:{values:[$id]}},{term:{searchable:true}},{term:{projection_version:1}}]}}}')
stage=probe_read
verified=$(business_request -H 'Content-Type: application/json' -X POST "$es_url/$read_alias/_count" --data-binary "$verify_query")
printf '%s' "$verified" | jq -e '.count == 1 and ._shards.failed == 0' >/dev/null ||
  { echo "Knowledge readiness probe not visible through read alias $read_alias" >&2; exit 1; }
stage=probe_cleanup
business_request -X DELETE "$es_url/$write_alias/_doc/$probe_id?refresh=true" >/dev/null
cleanup_needed=false
verified=$(business_request -H 'Content-Type: application/json' -X POST "$es_url/$read_alias/_count" --data-binary "$verify_query")
printf '%s' "$verified" | jq -e '.count == 0 and ._shards.failed == 0' >/dev/null ||
  { echo "Knowledge readiness probe still visible after cleanup" >&2; exit 1; }

echo "Elasticsearch knowledge index bootstrap completed for $write_index analyzer=$analyzer; business projection probe passed"

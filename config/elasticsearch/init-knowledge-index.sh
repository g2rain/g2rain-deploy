#!/bin/sh
set -eu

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

attempt=1
while ! request --max-time 8 "$es_url/_cluster/health?wait_for_status=yellow&timeout=5s" >/dev/null; do
  if [ "$attempt" -ge 30 ]; then
    echo "Elasticsearch did not become ready in time" >&2
    exit 1
  fi
  attempt=$((attempt + 1))
  sleep 2
done

# SmartCN 为官方额外分析插件；默认分析器依赖它时必须先确认全节点已安装。
if [ "$analyzer" = "smartcn" ] || [ "$require_smartcn" = "true" ]; then
  plugins_json=$(request "$es_url/_nodes/plugins")
  echo "$plugins_json" | grep -q '"analysis-smartcn"' \
    || { echo "analysis-smartcn plugin missing; refuse index bootstrap (use g2rain/elasticsearch-smartcn image)" >&2; exit 1; }
fi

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

request -H 'Content-Type: application/json' -X PUT "$es_url/_security/role/knowledge_projection" --data "{\"cluster\":[],\"indices\":[{\"names\":[\"$read_alias\",\"$write_alias\"],\"privileges\":[\"read\",\"write\",\"view_index_metadata\"]}]}" >/dev/null
user_status=$(curl --silent --output /dev/null --write-out '%{http_code}' --user "$admin_user:$admin_password" "$es_url/_security/user/$knowledge_user")
if [ "$user_status" = 404 ]; then
  request -H 'Content-Type: application/json' -X POST "$es_url/_security/user/$knowledge_user" --data "{\"password\":\"$knowledge_password\",\"roles\":[\"knowledge_projection\"],\"full_name\":\"G2Rain knowledge projection\"}" >/dev/null
elif [ "$user_status" != 200 ]; then
  echo "Cannot inspect Elasticsearch user $knowledge_user (HTTP $user_status)" >&2
  exit 1
fi

echo "Elasticsearch knowledge index bootstrap completed for $physical_index analyzer=$analyzer"

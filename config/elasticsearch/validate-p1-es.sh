#!/bin/sh
# RQ-009 P1 验收：插件、smartcn 分词样例、4096 维映射。需在已授权环境对运行中的 ES 执行。
set -eu

es_url="${ELASTICSEARCH_URL:-http://127.0.0.1:9200}"
admin_user="${ELASTICSEARCH_BOOTSTRAP_USERNAME:-elastic}"
admin_password="${ELASTICSEARCH_PASSWORD:?ELASTICSEARCH_PASSWORD is required}"
analyzer="${KNOWLEDGE_ES_ANALYZER:-smartcn}"

echo "== plugins =="
plugins_json=$(curl -fsS -u "$admin_user:$admin_password" "$es_url/_nodes/plugins")
if ! echo "$plugins_json" | grep -q analysis-smartcn; then
  echo "analysis-smartcn missing on node(s)" >&2
  exit 1
fi

echo "== analyze samples =="
for text in "退款流程" "启用中的文章分类" "报错 E-1042" "Model-X3 故障"; do
  body=$(printf '{"analyzer":"%s","text":"%s"}' "$analyzer" "$text")
  if ! curl -fsS -u "$admin_user:$admin_password" -H 'Content-Type: application/json' \
    -X POST "$es_url/_analyze" --data "$body" >/dev/null; then
    echo "analyze failed for: $text" >&2
    exit 1
  fi
  echo "ok: $text"
done

echo "== dense_vector dims =="
idx="${KNOWLEDGE_ES_WRITE_ALIAS:-g2rain_knowledge_chunks_write}"
mapping=$(curl -fsS -u "$admin_user:$admin_password" "$es_url/$idx/_mapping")
if ! echo "$mapping" | grep -q '"dims":4096'; then
  echo "expected content_vector dims=4096 on $idx" >&2
  exit 1
fi

echo "P1 Elasticsearch validation passed"

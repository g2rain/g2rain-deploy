# RQ-009：含官方 analysis-smartcn 插件的 Elasticsearch 镜像。
# 插件版本必须与基础镜像版本一致；每个节点使用同一镜像。
ARG ELASTICSEARCH_VERSION=8.19.26
FROM docker.elastic.co/elasticsearch/elasticsearch:${ELASTICSEARCH_VERSION}

USER root
RUN if ! command -v setpriv >/dev/null; then microdnf install -y util-linux-core && microdnf clean all; fi
RUN if ! command -v jq >/dev/null; then microdnf install -y jq && microdnf clean all; fi
RUN elasticsearch-plugin install --batch analysis-smartcn
COPY start-knowledge-es.sh /usr/local/bin/start-knowledge-es.sh
ENTRYPOINT ["/bin/tini", "--", "/bin/bash", "/usr/local/bin/start-knowledge-es.sh"]
CMD ["eswrapper"]

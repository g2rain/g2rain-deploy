# Elasticsearch 混合检索部署（RQ-009）

本说明覆盖 **P1 基础设施**：含 `analysis-smartcn` 的 ES 镜像、插件健康检查、索引初始化与三条部署路径。Milvus 仅在存量迁移场景需要；全新部署可不引入。

## 版本与镜像

| 项 | 约定 |
| --- | --- |
| 候选版本 | **8.19.26**（8.19.x 维护线；P1 实测通过后冻结，勿回退到已停止常规修复的小版本） |
| 派生镜像 | `g2rain/elasticsearch-smartcn:8.19.26`（`elasticsearch/Dockerfile`） |
| 插件 | 官方 **analysis-smartcn**，与 ES 同版本，构建时 `elasticsearch-plugin install --batch analysis-smartcn` |
| 默认分析器 | `KNOWLEDGE_ES_ANALYZER=smartcn` |

构建：

```shell
docker build -t g2rain/elasticsearch-smartcn:8.19.26 -f elasticsearch/Dockerfile elasticsearch/
```

## 启用前检查

1. `.env` 设置 `ELASTICSEARCH_PASSWORD`、`ELASTICSEARCH_KNOWLEDGE_PASSWORD`；宿主机 `vm.max_map_count≥262144`；为 ES 数据、快照与 2G 内存上限预留空间。
2. 已构建上述派生镜像，且 `ELASTICSEARCH_IMAGE` 指向它（见 `env.example`）。
3. 容器入口准备挂载目录权限并降权。启动时解析现有读写别名，按实际索引更新 `knowledge_projection`，并使用业务账号通过写别名执行 Bulk、`_update_by_query` 和删除，同时通过读别名校验探针可见性和清理结果。全部通过后才生成 Ready 标记。探针使用随机 ID 和独立的私有机构标识。
4. 本次升级需要重建 ES 派生镜像，为初始化脚本提供 `jq`。保留已有数据与快照卷。已有业务账号继续使用当前 ES 密码，启动时用配置的凭据验证；密码不匹配会阻止就绪。
5. 插件缺失会在创建索引前阻止初始化。
6. 启用 Knowledge 的 ES 配置前，确认目标 ES 已通过业务探针。跨主机部署时在 ES 所在主机应用本节配置。

## P1 实测验收

写别名及其实际索引的业务授权包含 `maintenance`，供发布和回填提交 `_update_by_query?refresh=true` 后刷新索引。权限随容器启动应用。

宿主机可通过 `http://127.0.0.1:9200` 访问 ES。跨主机联调时，在 `.env` 中将 `ELASTICSEARCH_BIND_IP` 设为宿主机内网 IP，并按需设置 `ELASTICSEARCH_PORT`。修改映射后需重新创建 ES 容器。

在部署目录执行以下命令。Compose 会构建本地派生镜像并启动 ES，初始化随容器启动自动执行。`--pull never` 禁止 Compose 拉取派生镜像，首次构建仍需能获取 Dockerfile 的基础镜像及 SmartCN 插件。

```shell
docker compose -f docker-compose.yml -f business.d/g2rain-knowledge.yml up -d --build --pull never elasticsearch
```

在已授权环境、ES 已健康后执行：

```shell
docker compose -f docker-compose.yml -f business.d/g2rain-knowledge.yml exec elasticsearch \
  /bin/sh -c 'ELASTICSEARCH_PASSWORD="$ELASTIC_PASSWORD" /bin/sh /bootstrap/validate-p1-es.sh'
# 或对运行中节点：
ELASTICSEARCH_PASSWORD=... /bin/sh config/elasticsearch/validate-p1-es.sh
```

通过标准：插件在线；中文 / 中英混合 / 型号 / 错误码 `_analyze` 成功；写别名映射 `content_vector.dims=4096`。

## 部署路径

| 场景 | 策略 |
| --- | --- |
| 全新部署 | 只部署 ES（含 smartcn）；可不启 Milvus（见下方 override） |
| 可停机升级 | 停写 → 全量重建 ES → 对账 → 切换 → 回退窗口 → 退 Milvus |
| 必须在线 | 双写 / 影子 / 灰度（高成本，非默认） |

全新部署参考覆盖片段：`docs/operations/g2rain-knowledge-es-only.override.example.yml`（须显式 `-f` 追加，勿放入 `business.d/`；合并前确认依赖与健康检查）。

## 重建与切换

不得原地修改 `dense_vector` 维度、分析器或已投影文档。创建新版本物理索引，全量投影与验收通过后，在单个 `_aliases` 请求中切换读写别名。容器启动初始化会保留已有别名。

## 回滚

将别名原子切回已验证旧索引；若 ES 不可用且仍在迁移期，关闭后端 ES 开关回退 Milvus（依赖后端运行时开关）。

## PDF 解析时 Docling 重启

PDF 版面分析和 OCR 的内存峰值取决于页数和页面内容。联调默认使用一个 worker，容器内存上限为 4G。通过部署目录的 `.env` 调整 `DOCLING_MEMORY_LIMIT` 和 `DOCLING_SERVE_ENG_LOC_NUM_WORKERS`。共享宿主机应先确认内存余量。

同步配置后用原有 Compose 文件组合重建 `docling-serve`，再重试原 PDF 任务。保留模型缓存。若仍中断，按故障时间检查 Docker OOM 事件和宿主机内核日志。

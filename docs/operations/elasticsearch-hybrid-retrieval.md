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
3. 启动后确认：`elasticsearch` healthy（健康检查含 `_nodes/plugins` 中的 `analysis-smartcn`）；`elasticsearch-init` exited 0。
4. 插件缺失时：节点健康检查失败，或 init 在建索引前失败并可观测——**禁止**在无插件时创建依赖 smartcn 的索引。
5. 后端完成投影接入前保持 `KNOWLEDGE_ELASTICSEARCH_ENABLED=false`。

## P1 实测验收

在已授权环境、ES 已健康后执行：

```shell
docker compose exec elasticsearch-init /bin/sh /bootstrap/validate-p1-es.sh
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

全新部署参考覆盖片段：`business.d/g2rain-knowledge-es-only.override.example.yml`（合并前确认依赖与健康检查）。

## 重建与切换

不得原地修改 `dense_vector` 维度、分析器或已投影文档。创建新版本物理索引，全量投影与验收通过后，在单个 `_aliases` 请求中切换读写别名。`elasticsearch-init` 仅首次创建，不会切换已有别名。

## 回滚

将别名原子切回已验证旧索引；若 ES 不可用且仍在迁移期，关闭后端 ES 开关回退 Milvus（依赖后端运行时开关）。
